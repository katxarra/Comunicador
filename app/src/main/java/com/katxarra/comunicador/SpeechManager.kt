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
    private var speechRate = 0.9f
    private var volume = 1.0f
    private var language = "es"

    private val speechAttributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    override fun onInit(status: Int) {
        ready = status == TextToSpeech.SUCCESS
        if (!ready) return
        runCatching { textToSpeech.setAudioAttributes(speechAttributes) }
        selectLanguage(language)
        textToSpeech.setSpeechRate(speechRate)
    }

    /** Elige el mejor idioma disponible para no quedarse en silencio si falta es-ES. */
    private fun selectLanguage(language: String) {
        val candidates = if (language == "en") {
            listOf(Locale.US, Locale.UK, Locale.getDefault(), Locale("es", "ES"))
        } else {
            listOf(Locale("es", "ES"), Locale("es"), Locale.getDefault(), Locale.US)
        }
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

    fun setLanguage(value: String) {
        language = if (value == "en") "en" else "es"
        if (ready) selectLanguage(language)
    }

    fun setSpeechRate(rate: Float) {
        speechRate = rate.coerceIn(0.5f, 1.5f)
        if (ready) textToSpeech.setSpeechRate(speechRate)
    }

    /**
     * Ajusta el volumen de la voz (0..1).
     * Si [applyToStream] es true, aplica también el volumen multimedia del sistema,
     * de modo que el control tenga efecto real en la salida de audio.
     */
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
        if (!ready || text.isBlank()) return
        requestAudioFocus()
        val params = Bundle().apply {
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, volume)
        }
        textToSpeech.speak(
            text.trim(),
            TextToSpeech.QUEUE_FLUSH,
            params,
            "comunicador-phrase"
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
