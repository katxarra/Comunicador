package com.katxarra.comunicador

import android.content.Context
import android.net.Uri
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

class BoardBackupManager(private val context: Context) {
    private val boardStore = BoardStore(context)
    private val recordingDir = File(context.filesDir, "audio_recordings")

    fun exportBackup(destinationUri: Uri): Boolean {
        return runCatching {
            context.contentResolver.openOutputStream(destinationUri)?.use { outputStream ->
                ZipOutputStream(outputStream).use { zipOut ->
                    // 1. Guardar tableros JSON
                    val boardsFile = File(context.filesDir, "boards.json")
                    if (boardsFile.exists()) {
                        zipOut.putNextEntry(ZipEntry("boards.json"))
                        FileInputStream(boardsFile).use { it.copyTo(zipOut) }
                        zipOut.closeEntry()
                    }

                    // 2. Guardar grabaciones de audio
                    if (recordingDir.exists() && recordingDir.isDirectory) {
                        recordingDir.listFiles()?.forEach { file ->
                            if (file.isFile) {
                                zipOut.putNextEntry(ZipEntry("audio_recordings/${file.name}"))
                                FileInputStream(file).use { it.copyTo(zipOut) }
                                zipOut.closeEntry()
                            }
                        }
                    }
                }
            }
            true
        }.getOrElse { false }
    }

    fun importBackup(sourceUri: Uri): Boolean {
        return runCatching {
            context.contentResolver.openInputStream(sourceUri)?.use { inputStream ->
                ZipInputStream(inputStream).use { zipIn ->
                    var entry = zipIn.nextEntry
                    while (entry != null) {
                        val name = entry.name
                        if (name == "boards.json") {
                            val boardsFile = File(context.filesDir, "boards.json")
                            FileOutputStream(boardsFile).use { fos -> zipIn.copyTo(fos) }
                        } else if (name.startsWith("audio_recordings/")) {
                            if (!recordingDir.exists()) recordingDir.mkdirs()
                            val audioFile = File(context.filesDir, name)
                            audioFile.parentFile?.mkdirs()
                            FileOutputStream(audioFile).use { fos -> zipIn.copyTo(fos) }
                        }
                        zipIn.closeEntry()
                        entry = zipIn.nextEntry
                    }
                }
            }
            true
        }.getOrElse { false }
    }
}
