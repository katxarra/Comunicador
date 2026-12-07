package com.katxarra.comunicador

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Bundle
import android.speech.tts.TextToSpeech
import java.util.Locale
import kotlin.math.roundToInt

class SpeechManager(context: Context) : TextToSpeech.OnInitListener {
    private val appContext = context.applicationContext
    private val audioManager =
        appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val textToSpeech = TextToSpeech(appContext, this)
    private var ready = false
    private var pendingText: String? = null
    private var lastSpokenText: String? = null
    private var lastSpokenTime: Long = 0L
    private var speechRate = 0.82f // Más pausado y humano
    private var pitch = 1.05f      // Tono ligeramente más cálido y natural
    private var volume = 1.0f

    private val speechAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    override fun onInit(status: Int) {
        ready = status == TextToSpeech.SUCCESS
        if (!ready) return
        runCatching { textToSpeech.setAudioAttributes(speechAttributes) }
        selectLanguage()
        textToSpeech.setSpeechRate(speechRate)
        textToSpeech.setPitch(pitch)
        warmup()

        pendingText?.let { text ->
            pendingText = null
            speak(text)
        }
    }

    private fun warmup() {
        runCatching {
            val params = Bundle().apply {
                putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 0f)
            }
            textToSpeech.speak(" ", TextToSpeech.QUEUE_FLUSH, params, "ziovo-warmup")
        }
    }

    private fun selectLanguage() {
        val candidates = listOf(
            Locale("es", "ES"),
            Locale("es"),
            Locale.getDefault(),
            Locale.US
        )
        for (locale in candidates) {
            val result = textToSpeech.setLanguage(locale)
            if (result != TextToSpeech.LANG_MISSING_DATA &&
                result != TextToSpeech.LANG_NOT_SUPPORTED
            ) {
                return
            }
        }
    }

    fun isReady(): Boolean = ready

    fun setSpeechRate(rate: Float) {
        speechRate = rate.coerceIn(0.5f, 1.5f)
        if (ready) textToSpeech.setSpeechRate(speechRate)
    }

    fun setPitch(newPitch: Float) {
        pitch = newPitch.coerceIn(0.5f, 2.0f)
        if (ready) textToSpeech.setPitch(pitch)
    }

    fun setVolume(value: Float, applyToStream: Boolean = false) {
        volume = value.coerceIn(0f, 1f)
        if (applyToStream) {
            runCatching {
                val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                audioManager.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    (max * volume).roundToInt(),
                    0
                )
            }
        }
    }

    fun speak(text: String) {
        val trimmed = text.trim()
        if (trimmed.isBlank()) return

        if (!ready) {
            pendingText = trimmed
            return
        }

        val now = System.currentTimeMillis()
        if (trimmed == lastSpokenText && (now - lastSpokenTime) < 300L) {
            return
        }
        lastSpokenText = trimmed
        lastSpokenTime = now

        requestAudioFocus()
        val params = Bundle().apply {
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, volume)
        }
        textToSpeech.speak(
            trimmed,
            TextToSpeech.QUEUE_FLUSH,
            params,
            "ziovo-phrase"
        )
    }

    private fun requestAudioFocus() {
        val request = AudioFocusRequest
            .Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(speechAttributes)
            .setWillPauseWhenDucked(false)
            .build()
        runCatching { audioManager.requestAudioFocus(request) }
    }

    fun stop() {
        textToSpeech.stop()
    }

    fun shutdown() {
        textToSpeech.stop()
        textToSpeech.shutdown()
    }
}
