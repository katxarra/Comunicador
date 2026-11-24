package com.katxarra.comunicador

import android.content.Context

class CommunicationSettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_visual_settings", Context.MODE_PRIVATE)

    fun language(): String = prefs.getString("language", "es")?.takeIf { it in setOf("es", "en", "pt") } ?: "es"
    fun setLanguage(value: String) = prefs.edit().putString("language", value.takeIf { it in setOf("es", "en", "pt") } ?: "es").apply()

    fun columns(): Int = prefs.getInt("columns", 5).coerceIn(2, 6)
    fun setColumns(value: Int) = prefs.edit().putInt("columns", value.coerceIn(2, 6)).apply()

    fun speechRate(): Float = prefs.getFloat("speech_rate", 0.9f).coerceIn(0.5f, 1.5f)
    fun setSpeechRate(value: Float) = prefs.edit().putFloat("speech_rate", value.coerceIn(0.5f, 1.5f)).apply()

    fun voiceId(): Int = prefs.getInt("voice_id", 0).coerceIn(0, 9)
    fun setVoiceId(value: Int) = prefs.edit().putInt("voice_id", value.coerceIn(0, 9)).apply()

    fun volume(): Float = prefs.getFloat("volume", 1f).coerceIn(0f, 1f)
    fun setVolume(value: Float) = prefs.edit().putFloat("volume", value.coerceIn(0f, 1f)).apply()
}
