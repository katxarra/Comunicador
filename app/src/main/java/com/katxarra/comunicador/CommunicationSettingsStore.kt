package com.katxarra.comunicador

import android.content.Context

class CommunicationSettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_visual_settings", Context.MODE_PRIVATE)

    fun columns(): Int = prefs.getInt("columns", 3).coerceIn(2, 5)
    fun setColumns(value: Int) = prefs.edit().putInt("columns", value.coerceIn(2, 5)).apply()

    fun speechRate(): Float = prefs.getFloat("speech_rate", 0.9f).coerceIn(0.5f, 1.5f)
    fun setSpeechRate(value: Float) = prefs.edit().putFloat("speech_rate", value.coerceIn(0.5f, 1.5f)).apply()
}
