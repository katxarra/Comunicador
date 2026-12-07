package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit

class AacAnalyticsStore(context: Context) {
    private val prefs = context.getSharedPreferences("ziovo_analytics", Context.MODE_PRIVATE)

    fun logPhraseSpoken(phrase: String) {
        val total = prefs.getInt("total_phrases_spoken", 0) + 1
        prefs.edit {
            putInt("total_phrases_spoken", total)
            putLong("last_spoken_time", System.currentTimeMillis())
        }
    }

    fun getTotalPhrasesSpoken(): Int {
        return prefs.getInt("total_phrases_spoken", 0)
    }

    fun getUsageSummary(): String {
        val total = getTotalPhrasesSpoken()
        return "Total de frases pronunciadas: $total\nEstado: Sincronizado localmente (Privacidad 100%)"
    }
}
