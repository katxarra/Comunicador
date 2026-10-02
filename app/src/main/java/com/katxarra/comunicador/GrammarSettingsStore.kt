package com.katxarra.comunicador

import android.content.Context

class GrammarSettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_settings", Context.MODE_PRIVATE)

    fun isGrammarEnabled(): Boolean = prefs.getBoolean("grammar_enabled", false)

    fun setGrammarEnabled(enabled: Boolean) {
        prefs.edit().putBoolean("grammar_enabled", enabled).apply()
    }
}
