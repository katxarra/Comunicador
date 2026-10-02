package com.katxarra.comunicador

data class CommunicationButton(
    val id: String,
    val label: String,
    val speech: String = label,
    val icon: String = "💬",
    val targetBoardId: String? = null
)

data class CommunicationBoard(
    val id: String,
    val title: String,
    val buttons: List<CommunicationButton>
)

object DefaultBoards {
    val all: List<CommunicationBoard> = listOf(
        CommunicationBoard(
            id = "home",
            title = "Inicio",
            buttons = listOf(
                CommunicationButton("want", "Quiero", icon = "🙋"),
                CommunicationButton("food", "Comida", icon = "🍎", targetBoardId = "food"),
                CommunicationButton("drink", "Bebida", icon = "🥤"),
                CommunicationButton("bathroom", "Baño", icon = "🚽"),
                CommunicationButton("sleep", "Dormir", icon = "🛏️"),
                CommunicationButton("family", "Familia", icon = "👨‍👩‍👧"),
                CommunicationButton("happy", "Feliz", icon = "😊"),
                CommunicationButton("sad", "Triste", icon = "😢"),
                CommunicationButton("help", "Ayuda", icon = "🆘")
            )
        ),
        CommunicationBoard(
            id = "food",
            title = "Comida",
            buttons = listOf(
                CommunicationButton("apple", "Manzana", icon = "🍎"),
                CommunicationButton("banana", "Plátano", icon = "🍌"),
                CommunicationButton("bread", "Pan", icon = "🍞"),
                CommunicationButton("pizza", "Pizza", icon = "🍕"),
                CommunicationButton("rice", "Arroz", icon = "🍚"),
                CommunicationButton("meat", "Carne", icon = "🥩"),
                CommunicationButton("pasta", "Pasta", icon = "🍝"),
                CommunicationButton("sandwich", "Sándwich", icon = "🥪")
            )
        )
    )

    fun byId(id: String): CommunicationBoard =
        all.firstOrNull { it.id == id } ?: all.first()
}
