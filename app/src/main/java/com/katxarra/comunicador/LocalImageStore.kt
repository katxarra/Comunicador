package com.katxarra.comunicador

import android.content.Context
import android.net.Uri
import android.graphics.BitmapFactory
import java.io.File
import java.io.FileOutputStream
import java.util.UUID

/**
 * Copies caregiver-selected images into app-private storage.
 * AAC boards therefore keep working offline and do not depend on a
 * document provider's temporary URI permission.
 */
class LocalImageStore(context: Context) {
    private val appContext = context.applicationContext
    private val directory = File(appContext.filesDir, "pictograms").apply {
        if (!exists()) mkdirs()
    }

    fun importImage(uri: Uri): String {
        val destination = File(directory, "${UUID.randomUUID()}.img")
        val temp = File(directory, "${destination.name}.tmp")
        try {
            val input = appContext.contentResolver.openInputStream(uri)
                ?: error("No se pudo abrir la imagen seleccionada")
            input.use { source ->
                FileOutputStream(temp).use { output ->
                    val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                    var total = 0L
                    while (true) {
                        val count = source.read(buffer)
                        if (count < 0) break
                        total += count
                        require(total <= MAX_IMAGE_BYTES) { "La imagen supera el límite de 10 MB" }
                        output.write(buffer, 0, count)
                    }
                }
            }
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(temp.absolutePath, bounds)
            require(bounds.outWidth > 0 && bounds.outHeight > 0) { "El archivo seleccionado no es una imagen válida" }
            require(bounds.outWidth <= MAX_DIMENSION * 4 && bounds.outHeight <= MAX_DIMENSION * 4) {
                "La imagen tiene unas dimensiones demasiado grandes"
            }
            check(temp.renameTo(destination)) { "No se pudo guardar la imagen" }
            return destination.absolutePath
        } catch (error: Exception) {
            temp.delete()
            destination.delete()
            throw error
        }
    }


    private companion object {
        const val MAX_IMAGE_BYTES = 10L * 1024L * 1024L
        const val MAX_DIMENSION = 4096
    }
}
