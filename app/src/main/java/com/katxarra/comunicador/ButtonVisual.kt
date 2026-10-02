package com.katxarra.comunicador

import android.graphics.BitmapFactory
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.*
import androidx.compose.ui.res.painterResource
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

@Composable
fun ButtonVisual(
    button: CommunicationButton,
    modifier: Modifier = Modifier
) {
    when (button.visualType) {
        VisualType.EMOJI -> {
            Text(button.icon, modifier = modifier, fontSize = 42.sp)
        }

        VisualType.PHOTO -> {
            PhotoVisual(
                uriString = button.visualRef,
                fallback = button.icon,
                modifier = modifier
            )
        }

        VisualType.PICTOGRAM -> {
            Text(
                text = button.visualRef?.takeIf { it.isNotBlank() } ?: button.icon,
                modifier = modifier,
                fontSize = 42.sp
            )
        }
    }
}

@Composable
private fun PhotoVisual(
    uriString: String?,
    fallback: String,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    var bitmap by remember(uriString) { mutableStateOf<android.graphics.Bitmap?>(null) }

    LaunchedEffect(uriString) {
        bitmap = if (!uriString.isNullOrBlank()) {
            withContext(Dispatchers.IO) {
                runCatching {
                    context.contentResolver.openInputStream(android.net.Uri.parse(uriString))?.use {
                        BitmapFactory.decodeStream(it)
                    }
                }.getOrNull()
            }
        } else {
            null
        }
    }

    if (bitmap != null) {
        Image(
            bitmap = bitmap!!.asImageBitmap(),
            contentDescription = null,
            modifier = modifier,
            contentScale = ContentScale.Crop
        )
    } else {
        Box(
            modifier = modifier,
            contentAlignment = Alignment.Center
        ) {
            Text(fallback, fontSize = 42.sp)
        }
    }
}
