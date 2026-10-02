package com.katxarra.comunicador

import android.content.Context
import android.speech.tts.TextToSpeech
import java.util.Locale

class SpeechManager(context: Context) : TextToSpeech.OnInitListener {
    private val textToSpeech = TextToSpeech(context.applicationContext, this)
    private var ready = false

    override fun onInit(status: Int) {
        ready = status == TextToSpeech.SUCCESS
        if (ready) {
            textToSpeech.language = Locale("es", "ES")
            textToSpeech.setSpeechRate(0.9f)
        }
    }

    fun setSpeechRate(rate: Float) {\n        if (ready) textToSpeech.setSpeechRate(rate.coerceIn(0.5f, 1.5f))\n    }\n\n    fun speak(text: String) {
        if (ready && text.isNotBlank()) {
            textToSpeech.speak(
                text.trim(),
                TextToSpeech.QUEUE_FLUSH,
                null,
                "comunicador-phrase"
            )
        }
    }

    fun stop() {
        textToSpeech.stop()
    }

    fun shutdown() {
        textToSpeech.stop()
        textToSpeech.shutdown()
    }
}
