package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit

class CommunicationSettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_visual_settings", Context.MODE_PRIVATE)

    fun columns(): Int = prefs.getInt("columns", 7).coerceIn(4, 8)
    fun setColumns(value: Int) = prefs.edit { putInt("columns", value.coerceIn(4, 8)) }

    fun speechRate(): Float = prefs.getFloat("speech_rate", 0.82f).coerceIn(0.5f, 1.5f)
    fun setSpeechRate(value: Float) = prefs.edit { putFloat("speech_rate", value.coerceIn(0.5f, 1.5f)) }

    fun pitch(): Float = prefs.getFloat("pitch", 1.05f).coerceIn(0.5f, 2.0f)
    fun setPitch(value: Float) = prefs.edit { putFloat("pitch", value.coerceIn(0.5f, 2.0f)) }

    fun volume(): Float = prefs.getFloat("volume", 1f).coerceIn(0f, 1f)
    fun setVolume(value: Float) = prefs.edit { putFloat("volume", value.coerceIn(0f, 1f)) }
}
