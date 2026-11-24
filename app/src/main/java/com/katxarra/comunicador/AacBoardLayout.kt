package com.katxarra.comunicador

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics

/**
 * Tablet-first AAC board. On the home board, everyday vocabulary stays in
 * the main grid and all category folders are grouped in a compact lower rail.
 */
@Composable
fun AacBoardLayout(
    board: CommunicationBoard,
    preferredColumns: Int,
    onButtonClick: (CommunicationButton) -> Unit,
    language: String = "es"
) {
    val configuration = LocalConfiguration.current
    val landscape = configuration.screenWidthDp > configuration.screenHeightDp

    if (board.id == "home" && landscape) {
        val folders = board.buttons.filter { it.targetBoardId != null }
        val words = board.buttons.filter { it.targetBoardId == null }

        Column(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            LazyVerticalGrid(
                columns = GridCells.Fixed(7),
                modifier = Modifier.weight(1f).fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(6.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                userScrollEnabled = true
            ) {
                items(words, key = { it.id }) { button ->
                    AacButtonTile(button = button, folder = false, compact = false) {
                        onButtonClick(button)
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    when (language) { "en" -> "CATEGORIES"; "pt" -> "CATEGORIAS"; else -> "CATEGORÍAS" },
                    color = Color(0xFF333333),
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 1.2.sp
                )
                Spacer(Modifier.weight(1f))
                Text(
                    when (language) { "en" -> "${folders.size} boards"; "pt" -> "${folders.size} painéis"; else -> "${folders.size} tableros" },
                    color = Color(0xFF666666),
                    fontSize = 10.sp
                )
            }

            LazyVerticalGrid(
                columns = GridCells.Fixed(7),
                modifier = Modifier.fillMaxWidth().height(126.dp),
                verticalArrangement = Arrangement.spacedBy(5.dp),
                horizontalArrangement = Arrangement.spacedBy(5.dp),
                userScrollEnabled = false
            ) {
                items(folders, key = { it.id }) { button ->
                    AacButtonTile(button = button, folder = true, compact = true) {
                        onButtonClick(button)
                    }
                }
            }
        }
    } else {
        val columns = if (landscape) preferredColumns.coerceIn(4, 8) else 4
        LazyVerticalGrid(
            columns = GridCells.Fixed(columns),
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(6.dp),
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            items(board.buttons, key = { it.id }) { button ->
                AacButtonTile(
                    button = button,
                    folder = button.targetBoardId != null,
                    compact = false
                ) { onButtonClick(button) }
            }
        }
    }
}

@Composable
private fun AacButtonTile(
    button: CommunicationButton,
    folder: Boolean,
    compact: Boolean,
    onClick: () -> Unit
) {
    val shape = RoundedCornerShape(if (folder) 12.dp else 10.dp)
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .aspectRatio(if (compact) 1.45f else 1.12f)
            .clickable(onClick = onClick)
            .semantics {
                contentDescription = if (folder) "${button.label}, categoría" else "${button.label}, ${button.speech}"
                role = Role.Button
            },
        shape = shape,
        colors = CardDefaults.cardColors(
            containerColor = if (folder) Color.White else buttonColor(button)
        ),
        border = if (folder) BorderStroke(2.dp, Color(0xFFF39A36)) else null,
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(
                horizontal = if (compact) 3.dp else 4.dp,
                vertical = if (compact) 3.dp else 5.dp
            ),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            ButtonVisual(
                button = button,
                modifier = Modifier.size(if (compact) 34.dp else 58.dp)
            )
            Text(
                text = button.label,
                color = Color(0xFF171717),
                fontSize = if (compact) 11.sp else 14.sp,
                fontWeight = if (folder) FontWeight.SemiBold else FontWeight.Medium,
                textAlign = TextAlign.Center,
                maxLines = if (compact) 1 else 2,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}
