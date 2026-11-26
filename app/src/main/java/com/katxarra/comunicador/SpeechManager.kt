package com.katxarra.comunicador

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import com.k2fsa.sherpa.onnx.GenerationConfig
import com.k2fsa.sherpa.onnx.OfflineTts
import com.k2fsa.sherpa.onnx.getOfflineTtsConfig
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Offline neural speech for the AAC communicator.
 *
 * The Supertonic 3 model is bundled in app assets. Initialization, inference
 * and PCM playback run on a dedicated worker thread; no Android system TTS
 * engine or network service is used.
 */
enum class SpeechStatus { LOADING, READY, ERROR }

class SpeechManager(context: Context) {
    private val appContext = context.applicationContext
    private val audioManager =
        appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val worker = Executors.newSingleThreadExecutor()
    private val closed = AtomicBoolean(false)
    private val utteranceGeneration = AtomicLong(0L)
    private val mutableStatus = MutableStateFlow(SpeechStatus.LOADING)
    val status: StateFlow<SpeechStatus> = mutableStatus.asStateFlow()
    private val mutablePlaybackError = MutableStateFlow<String?>(null)
    val playbackError: StateFlow<String?> = mutablePlaybackError.asStateFlow()

    @Volatile
    private var ready = false

    @Volatile
    private var initializationError: String? = null

    @Volatile
    private var language = "es"

    @Volatile
    private var speechRate = 0.9f

    @Volatile
    private var speakerId = 0

    @Volatile
    private var volume = 1.0f

    @Volatile
    private var activeTrack: AudioTrack? = null

    // Accessed only on worker. Repeated AAC words can reuse their waveform
    // instead of running neural inference on every tap.
    private var tts: OfflineTts? = null
    private data class CachedUtterance(val samples: FloatArray, val sampleRate: Int)
    private val utteranceCache = LinkedHashMap<String, CachedUtterance>(16, 0.75f, true)
    private var cachedSampleCount = 0
    private companion object {
        const val MAX_CACHED_UTTERANCES = 32
        const val MAX_CACHED_TEXT_LENGTH = 240
        // Four diffusion steps are a deliberate latency/quality trade-off for AAC.
        // The previous eight-step setting made first-time phrases noticeably slow.
        const val TTS_NUM_STEPS = 4
        const val MAX_CACHED_SAMPLES = 1_000_000 // about 4 MB of Float32 audio
        const val MODEL_ASSET_DIR =
            "tts/sherpa-onnx-supertonic-3-tts-int8-2026-05-11"
    }

    private val speechAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    init {
        worker.execute {
            try {
                val config = getOfflineTtsConfig(
                    modelDir = MODEL_ASSET_DIR,
                    isSupertonic = true,
                    durationPredictor = "duration_predictor.int8.onnx",
                    textEncoder = "text_encoder.int8.onnx",
                    vectorEstimator = "vector_estimator.int8.onnx",
                    supertonicVocoder = "vocoder.int8.onnx",
                    ttsJson = "tts.json",
                    unicodeIndexer = "unicode_indexer.bin",
                    voiceStyle = "voice.bin",
                    numThreads = 2
                )
                val engine = OfflineTts(
                    assetManager = appContext.assets,
                    config = config
                )
                tts = engine

                // Run one short inference before enabling the Speak controls.
                // Supertonic can otherwise incur a noticeable first-use delay
                // while its native inference path initializes on the first tap.
                // Keep this synchronous: the callback JNI path has caused
                // native SIGABRT crashes on Android devices.
                // Keep the warm-up waveform: this avoids throwing away the
                // first generated audio and repeating inference if the first
                // spoken phrase is the same greeting.
                val warmupAudio = engine.generateWithConfig(
                    text = "Hola.",
                    config = GenerationConfig(
                        sid = 0,
                        speed = speechRate,
                        numSteps = TTS_NUM_STEPS,
                        extra = mapOf("lang" to "es")
                    )
                )
                if (warmupAudio.samples.isNotEmpty() && warmupAudio.samples.size <= MAX_CACHED_SAMPLES) {
                    val warmupKey = "es|0|$speechRate|Hola."
                    val ownedSamples = warmupAudio.samples.copyOf()
                    utteranceCache[warmupKey] = CachedUtterance(ownedSamples, warmupAudio.sampleRate)
                    cachedSampleCount += ownedSamples.size
                }

                // Allocate audio output during model warm-up, not on the user's first tap.
                createOrReuseAudioTrack(warmupAudio.sampleRate)
                ready = true
                mutableStatus.value = SpeechStatus.READY
            } catch (error: Throwable) {
                initializationError = error.message ?: error.javaClass.simpleName
                mutablePlaybackError.value = "No se pudo cargar la voz neuronal: $initializationError"
                ready = false
                mutableStatus.value = SpeechStatus.ERROR
            }
        }
    }

    fun isReady(): Boolean = ready

    fun getInitializationError(): String? = initializationError

    fun setLanguage(value: String) {
        language = value.takeIf { it in setOf("es", "en", "pt") } ?: "es"
    }

    fun setSpeechRate(rate: Float) {
        speechRate = rate.coerceIn(0.65f, 1.35f)
    }

    fun setSpeakerId(value: Int) { speakerId = value.coerceIn(0, 9) }

    /** Changes only this app's speech volume; never changes device media volume. */
    fun setVolume(value: Float) {
        volume = value.coerceIn(0f, 1f)
        activeTrack?.let { track -> runCatching { track.setVolume(volume) } }
    }

    /**
     * AudioTrack creation is relatively expensive on some Android devices.
     * Keep one streaming track alive and reuse it between phrases.
     * Called on the speech worker, except volume/stop controls.
     */
    private fun createOrReuseAudioTrack(sampleRate: Int): AudioTrack {
        val existing = activeTrack
        if (existing != null && existing.state == AudioTrack.STATE_INITIALIZED &&
            existing.sampleRate == sampleRate
        ) return existing

        runCatching { existing?.release() }
        val minBuffer = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        check(minBuffer > 0) { "Android no pudo crear el búfer de audio" }
        val created = AudioTrack.Builder()
            .setAudioAttributes(speechAttributes)
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(maxOf(minBuffer, sampleRate / 5 * 2))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
        check(created.state == AudioTrack.STATE_INITIALIZED) {
            "Android no pudo inicializar la salida de audio"
        }
        created.setVolume(volume)
        activeTrack = created
        return created
    }

    private val preparationGeneration = AtomicLong(0L)

    /**
     * Prepare the current phrase without playing it. The UI calls this after a
     * short pause while the user builds a message, so Speak can usually use a
     * cached waveform instead of waiting for neural inference.
     */
    fun prepare(text: String) {
        val normalized = text.trim()
        if (closed.get() || !ready || normalized.isBlank()) return
        val preparation = preparationGeneration.incrementAndGet()
        val currentLanguage = language
        val currentSpeaker = speakerId
        val currentRate = speechRate
        worker.execute {
            if (closed.get() || preparation != preparationGeneration.get()) return@execute
            runCatching {
                getOrGenerateAudio(
                    normalized, currentLanguage, currentSpeaker, currentRate,
                    shouldKeep = { !closed.get() && preparation == preparationGeneration.get() }
                )
            }
        }
    }

    fun speak(text: String) {
        if (closed.get() || !ready || text.isBlank()) return

        // Keep the matching preparation valid: because both tasks share
        // the worker, Speak will run immediately after it and reuse its cache.
        mutablePlaybackError.value = null
        val generation = utteranceGeneration.incrementAndGet()
        worker.execute {
            if (closed.get() || generation != utteranceGeneration.get()) return@execute
            synthesizeAndPlay(text.trim(), generation)
        }
    }

    private fun getOrGenerateAudio(
        text: String,
        currentLanguage: String,
        currentSpeaker: Int,
        currentRate: Float,
        shouldKeep: () -> Boolean
    ): CachedUtterance {
        val cacheKey = "$currentLanguage|$currentSpeaker|$currentRate|$text"
        // Cache complete phrases too, not only single words. The phrase
        // preparation path must be able to reuse its waveform when Speak is
        // pressed; otherwise longer messages are synthesized twice.
        if (text.length <= MAX_CACHED_TEXT_LENGTH) {
            utteranceCache[cacheKey]?.let { return it }
        }

        val engine = tts ?: error("El motor de voz todavía no está disponible")
        val generatedAudio = engine.generateWithConfig(
            text = text,
            config = GenerationConfig(
                sid = currentSpeaker,
                speed = currentRate,
                numSteps = TTS_NUM_STEPS,
                extra = mapOf("lang" to currentLanguage)
            )
        )
        val generatedSamples = generatedAudio.samples
        check(generatedSamples.isNotEmpty()) { "La voz neuronal no generó muestras de audio" }
        val generatedRate = generatedAudio.sampleRate
        check(generatedRate > 0) { "La voz neuronal devolvió una frecuencia de muestreo no válida" }
        val generated = CachedUtterance(generatedSamples, generatedRate)

        if (shouldKeep() && text.length <= MAX_CACHED_TEXT_LENGTH &&
            generatedSamples.size <= MAX_CACHED_SAMPLES
        ) {
            val ownedSamples = generatedSamples.copyOf()
            utteranceCache.remove(cacheKey)?.let { previous ->
                cachedSampleCount -= previous.samples.size
            }
            utteranceCache[cacheKey] = CachedUtterance(ownedSamples, generatedRate)
            cachedSampleCount += ownedSamples.size
            while (utteranceCache.size > MAX_CACHED_UTTERANCES ||
                cachedSampleCount > MAX_CACHED_SAMPLES
            ) {
                val eldest = utteranceCache.entries.iterator()
                if (!eldest.hasNext()) break
                val removed = eldest.next().value
                cachedSampleCount -= removed.samples.size
                eldest.remove()
            }
        }
        return generated
    }

    private fun synthesizeAndPlay(text: String, generation: Long) {
        val engine = tts ?: return
        val currentLanguage = language
        var track: AudioTrack? = null
        var focusRequest: AudioFocusRequest? = null

        try {
            // Use the synchronous JNI API. The callback-based JNI API has had
            // Android SIGABRT failures when native inference invokes a Kotlin
            // callback from a worker thread. A native abort cannot be caught
            // by Kotlin and would send the whole app back to the launcher.
            val currentSpeaker = speakerId
            val currentRate = speechRate
            val audio = getOrGenerateAudio(
                text, currentLanguage, currentSpeaker, currentRate,
                shouldKeep = { !closed.get() && generation == utteranceGeneration.get() }
            )
            if (closed.get() || generation != utteranceGeneration.get()) return
            val samples = audio.samples
            val sampleRate = audio.sampleRate
            check(sampleRate > 0) { "La voz neuronal devolvió una frecuencia de muestreo no válida" }

            // Reuse the pre-created output; avoid AudioTrack setup on every tap.
            val audioTrack = createOrReuseAudioTrack(sampleRate)
            track = audioTrack
            audioTrack.setVolume(volume)

            focusRequest = AudioFocusRequest.Builder(
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
            )
                .setAudioAttributes(speechAttributes)
                .setWillPauseWhenDucked(false)
                .build()
            val focusResult = audioManager.requestAudioFocus(focusRequest)
            check(focusResult == AudioManager.AUDIOFOCUS_REQUEST_GRANTED) {
                "Android no concedió el foco de audio"
            }

            audioTrack.play()

            // Convert and stream the completed waveform in bounded chunks.
            // This avoids retaining a second full-size PCM copy.
            val chunkSize = 8_192
            var offset = 0
            while (offset < samples.size) {
                if (closed.get() || generation != utteranceGeneration.get()) return
                val count = minOf(chunkSize, samples.size - offset)
                val pcm = ShortArray(count) { index ->
                    (samples[offset + index].coerceIn(-1f, 1f) * Short.MAX_VALUE)
                        .toInt().toShort()
                }
                var writtenOffset = 0
                while (writtenOffset < pcm.size) {
                    if (closed.get() || generation != utteranceGeneration.get()) return
                    val written = audioTrack.write(
                        pcm,
                        writtenOffset,
                        pcm.size - writtenOffset,
                        AudioTrack.WRITE_BLOCKING
                    )
                    check(written > 0) { "Error escribiendo audio PCM: $written" }
                    writtenOffset += written
                }
                offset += count
            }

            // playbackHeadPosition is measured in mono PCM frames.
            while (generation == utteranceGeneration.get() &&
                audioTrack.playbackHeadPosition.toLong() < samples.size.toLong()
            ) {
                Thread.sleep(15)
            }
        } catch (error: Throwable) {
            val detail = error.message ?: error.javaClass.simpleName
            initializationError = detail
            mutablePlaybackError.value = "No se pudo reproducir el audio: $detail"
        } finally {
            // Keep the initialized track for the next phrase.
            runCatching {
                if (track != null && track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.pause()
                }
                track?.flush()
            }
            focusRequest?.let { request ->
                runCatching { audioManager.abandonAudioFocusRequest(request) }
            }
        }
    }

    fun stop() {
        utteranceGeneration.incrementAndGet()
        activeTrack?.let { track ->
            runCatching { track.pause() }
            runCatching { track.flush() }
        }
    }

    fun shutdown() {
        if (!closed.compareAndSet(false, true)) return
        stop()
        worker.execute {
            runCatching { activeTrack?.pause() }
            runCatching { activeTrack?.flush() }
            runCatching { activeTrack?.release() }
            activeTrack = null
            runCatching { tts?.free() }
            tts = null
            ready = false
            mutableStatus.value = SpeechStatus.ERROR
        }
        worker.shutdown()
    }

}
