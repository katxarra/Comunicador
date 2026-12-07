package com.katxarra.comunicador

import android.content.Context
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import java.io.File

class AudioClipPlayer(private val context: Context) {
    private var mediaPlayer: MediaPlayer? = null
    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false

    fun playFile(file: File, onComplete: () -> Unit = {}): Boolean {
        if (!file.exists() || file.length() == 0L) return false

        stopPlayback()
        runCatching {
            mediaPlayer = MediaPlayer().apply {
                setDataSource(file.absolutePath)
                prepare()
                setOnCompletionListener {
                    stopPlayback()
                    onComplete()
                }
                start()
            }
            true
        }.getOrElse {
            stopPlayback()
            false
        }
        return true
    }

    fun startRecording(outputFile: File): Boolean {
        stopPlayback()
        stopRecording()

        return runCatching {
            val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(context)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }

            recorder.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setAudioSamplingRate(44100)
                setAudioEncodingBitRate(96000)
                setOutputFile(outputFile.absolutePath)
                prepare()
                start()
            }
            mediaRecorder = recorder
            isRecording = true
            true
        }.getOrElse {
            stopRecording()
            false
        }
    }

    fun stopRecording(): Boolean {
        if (!isRecording) return false
        return runCatching {
            mediaRecorder?.apply {
                stop()
                release()
            }
            mediaRecorder = null
            isRecording = false
            true
        }.getOrElse {
            mediaRecorder = null
            isRecording = false
            false
        }
    }

    fun stopPlayback() {
        runCatching {
            mediaPlayer?.apply {
                if (isPlaying) stop()
                release()
            }
        }
        mediaPlayer = null
    }

    fun shutdown() {
        stopPlayback()
        stopRecording()
    }
}
