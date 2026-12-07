package com.katxarra.comunicador

import android.content.Context

class VoiceEngine(
    context: Context,
    val speechManager: SpeechManager = SpeechManager(context),
    val audioClipPlayer: AudioClipPlayer = AudioClipPlayer(context),
    val audioRecordingStore: AudioRecordingStore = AudioRecordingStore(context)
) {
    fun speakOrPlay(buttonId: String?, text: String) {
        if (!buttonId.isNullOrBlank() && audioRecordingStore.hasRecording(buttonId)) {
            val recordingFile = audioRecordingStore.getAudioFile(buttonId)
            val played = audioClipPlayer.playFile(recordingFile)
            if (played) return
        }

        // Fallback al motor TTS nativo
        speechManager.speak(text)
    }

    fun shutdown() {
        speechManager.shutdown()
        audioClipPlayer.shutdown()
    }
}
