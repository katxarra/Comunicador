package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit
import java.io.File

class AudioRecordingStore(context: Context) {
    private val recordingDir = File(context.filesDir, "audio_recordings").apply { if (!exists()) mkdirs() }
    private val prefs = context.getSharedPreferences("ziovo_audio_recordings", Context.MODE_PRIVATE)

    fun getAudioFile(buttonId: String): File {
        return File(recordingDir, "recording_$buttonId.m4a")
    }

    fun hasRecording(buttonId: String): Boolean {
        val file = getAudioFile(buttonId)
        return file.exists() && file.length() > 0
    }

    fun markRecordingSaved(buttonId: String) {
        prefs.edit { putBoolean("has_$buttonId", true) }
    }

    fun deleteRecording(buttonId: String): Boolean {
        val file = getAudioFile(buttonId)
        prefs.edit { remove("has_$buttonId") }
        return if (file.exists()) file.delete() else false
    }
}
