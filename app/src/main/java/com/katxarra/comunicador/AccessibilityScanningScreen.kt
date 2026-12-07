package com.katxarra.comunicador

import androidx.compose.foundation.border
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay

@Composable
fun rememberScanningState(
    itemCount: Int,
    enabled: Boolean,
    intervalMs: Long
): Int {
    var currentIndex by remember { mutableIntStateOf(-1) }

    LaunchedEffect(enabled, itemCount, intervalMs) {
        if (!enabled || itemCount <= 0) {
            currentIndex = -1
            return@LaunchedEffect
        }
        currentIndex = 0
        while (true) {
            delay(intervalMs)
            currentIndex = (currentIndex + 1) % itemCount
        }
    }

    return if (enabled && itemCount > 0) currentIndex else -1
}

fun Modifier.accessibleButton(
    label: String,
    categoryName: String,
    isScannedFocused: Boolean
): Modifier {
    val description = "$label, $categoryName"
    var base = this.semantics {
        this.contentDescription = description
    }
    if (isScannedFocused) {
        base = base.border(width = 3.dp, color = Color(0xFF176B67), shape = RoundedCornerShape(16.dp))
    }
    return base
}
