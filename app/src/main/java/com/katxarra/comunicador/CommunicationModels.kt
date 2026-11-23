package com.katxarra.comunicador

enum class VisualType { EMOJI, PICTOGRAM, PHOTO }

data class CommunicationButton(
    val id: String,
    val label: String,
    val speech: String = label,
    val icon: String = "💬",
    val visualType: VisualType = VisualType.PICTOGRAM,
    val visualRef: String? = null,
    val targetBoardId: String? = null
)

data class CommunicationBoard(
    val id: String,
    val title: String,
    val parentBoardId: String? = null,
    val buttons: List<CommunicationButton>
)

object DefaultBoards {
    val all: List<CommunicationBoard> = listOf(
        CommunicationBoard(
            id = "home",
            title = "Inicio",
            buttons = listOf(
                CommunicationButton("pronoun_i", "Yo", "yo", "👤"),
                CommunicationButton("pronoun_you", "Tú", "tú", "👉"),
                CommunicationButton("pronoun_he", "Él", "él", "👦"),
                CommunicationButton("pronoun_she", "Ella", "ella", "👧"),
                CommunicationButton("pronoun_we", "Nosotros", "nosotros", "👥"),
                CommunicationButton("want_action", "Quiero", "querer", "🙋"),
                CommunicationButton("have_action", "Tengo", "tener", "🫴"),
                CommunicationButton("make_action", "Hacer", "hacer", "🛠️"),
                CommunicationButton("go", "Ir", "ir", "🚶"),
                CommunicationButton("eat", "Comer", "comer", "🍽️"),
                CommunicationButton("drink_action", "Beber", "beber", "🥤"),
                CommunicationButton("need_action", "Necesito", "necesitar", "🙋"),
                CommunicationButton("can_action", "Puedo", "poder", "💪"),
                CommunicationButton("see_action", "Ver", "ver", "👀"),
                CommunicationButton("stop", "Parar", "parar", "🛑"),
                CommunicationButton("yes", "Sí", "sí", "👍"),
                CommunicationButton("no", "No", "no", "👎"),
                CommunicationButton("more", "Más", "más", "➕"),
                CommunicationButton("less", "Menos", "menos", "➖"),
                CommunicationButton("here", "Aquí", "aquí", "📍"),
                CommunicationButton("there", "Allí", "allí", "👉"),
                CommunicationButton("happy", "Feliz", "feliz", "😊"),
                CommunicationButton("sad", "Triste", "triste", "😢"),
                CommunicationButton("angry", "Enfadado", "enfadado", "😠"),
                CommunicationButton("tired", "Cansado", "cansado", "😴"),
                CommunicationButton("home_place", "Casa", "casa", "🏠"),
                CommunicationButton("school", "Colegio", "colegio", "🏫"),
                CommunicationButton("bathroom", "Baño", "baño", "🚽"),
                CommunicationButton("water", "Agua", "agua", "💧"),
                CommunicationButton("apple", "Manzana", "manzana", "🍎"),
                CommunicationButton("food", "Comida", "Comida", "🍎", targetBoardId = "food"),
                CommunicationButton("people", "Personas", "Personas", "👥", targetBoardId = "people"),
                CommunicationButton("actions", "Acciones", "Acciones", "🏃", targetBoardId = "actions"),
                CommunicationButton("places", "Lugares", "Lugares", "🏠", targetBoardId = "places"),
                CommunicationButton("emotions", "Emociones", "Emociones", "😊", targetBoardId = "emotions"),
                CommunicationButton("help", "Ayuda", "ayuda", "🆘"),
                CommunicationButton("phrases", "Frases", "Frases", "💬", targetBoardId = "phrases"),
                CommunicationButton("things", "Cosas", "Cosas", "🧸", targetBoardId = "things"),
                CommunicationButton("describing", "Describir", "Describir", "🎨", targetBoardId = "describing"),
                CommunicationButton("social", "Social", "Social", "🤝", targetBoardId = "social"),
                CommunicationButton("body", "Cuerpo", "Cuerpo", "🧍", targetBoardId = "body"),
                CommunicationButton("time", "Tiempo", "Tiempo", "🕒", targetBoardId = "time")
            )
        ),
        CommunicationBoard(
            id = "pronouns", title = "Personas gramaticales", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("pronoun_i", "Yo", "yo", "👤"),
                CommunicationButton("pronoun_you", "Tú", "tú", "👉"),
                CommunicationButton("pronoun_he", "Él", "él", "👦"),
                CommunicationButton("pronoun_she", "Ella", "ella", "👧"),
                CommunicationButton("pronoun_we", "Nosotros", "nosotros", "👥"),
                CommunicationButton("pronoun_you_plural", "Vosotros", "vosotros", "👥"),
                CommunicationButton("pronoun_they", "Ellos", "ellos", "👥")
            )
        ),
        CommunicationBoard(
            id = "people", title = "Personas", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("mother", "Mamá", icon = "👩"),
                CommunicationButton("father", "Papá", icon = "👨"),
                CommunicationButton("friends", "Amigos", icon = "👥")
            )
        ),
        CommunicationBoard(
            id = "food", title = "Comida", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("fruit", "Fruta", "Fruta", "🍓", targetBoardId = "fruit"),
                CommunicationButton("meal", "Comida", icon = "🍽️"),
                CommunicationButton("drinks", "Bebidas", "Bebidas", "🥤", targetBoardId = "drinks")
            )
        ),
        CommunicationBoard(
            id = "fruit", title = "Fruta", parentBoardId = "food",
            buttons = listOf(
                CommunicationButton("apple", "Manzana", icon = "🍎"),
                CommunicationButton("banana", "Plátano", icon = "🍌"),
                CommunicationButton("orange", "Naranja", icon = "🍊"),
                CommunicationButton("strawberry", "Fresa", icon = "🍓"),
                CommunicationButton("watermelon", "Sandía", icon = "🍉")
            )
        ),
        CommunicationBoard(
            id = "drinks", title = "Bebidas", parentBoardId = "food",
            buttons = listOf(
                CommunicationButton("water", "Agua", icon = "💧"),
                CommunicationButton("milk", "Leche", icon = "🥛"),
                CommunicationButton("juice", "Zumo", icon = "🧃")
            )
        ),
        CommunicationBoard(
            id = "places", title = "Lugares", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("home_place", "Casa", icon = "🏠"),
                CommunicationButton("school", "Colegio", icon = "🏫"),
                CommunicationButton("park", "Parque", icon = "🌳")
            )
        ),
        CommunicationBoard(
            id = "actions", title = "Acciones", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("want_action", "Querer", speech = "querer", icon = "🙋"),
                CommunicationButton("eat", "Comer", speech = "comer", icon = "🍽️"),
                CommunicationButton("drink_action", "Beber", speech = "beber", icon = "🥤"),
                CommunicationButton("go", "Ir", speech = "ir", icon = "🚶"),
                CommunicationButton("sleep_action", "Dormir", speech = "dormir", icon = "😴")
            )
        ),
        CommunicationBoard(
            id = "emotions", title = "Emociones", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("happy", "Feliz", icon = "😊"),
                CommunicationButton("sad", "Triste", icon = "😢"),
                CommunicationButton("angry", "Enfadado", icon = "😠"),
                CommunicationButton("tired", "Cansado", icon = "😴")
            )
        ),
        CommunicationBoard(
            id = "needs", title = "Necesidades", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("bathroom", "Baño", icon = "🚽"),
                CommunicationButton("help", "Ayuda", icon = "🆘"),
                CommunicationButton("pain", "Dolor", icon = "🤕"),
                CommunicationButton("water_need", "Agua", icon = "💧")
            )
        ),
        CommunicationBoard(
            id = "phrases", title = "Frases", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("please", "Por favor", icon = "🙏"),
                CommunicationButton("thanks", "Gracias", icon = "❤️"),
                CommunicationButton("yes", "Sí", icon = "👍"),
                CommunicationButton("no", "No", icon = "👎")
            )
        ),
        CommunicationBoard(
            id = "things", title = "Cosas", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("toy", "Juguete", icon = "🧸"),
                CommunicationButton("book", "Libro", icon = "📘"),
                CommunicationButton("ball", "Pelota", icon = "⚽"),
                CommunicationButton("phone", "Teléfono", icon = "📱"),
                CommunicationButton("music", "Música", icon = "🎵")
            )
        ),
        CommunicationBoard(
            id = "describing", title = "Describir", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("big", "Grande", icon = "↔️"),
                CommunicationButton("small", "Pequeño", icon = "↕️"),
                CommunicationButton("hot", "Caliente", icon = "🔥"),
                CommunicationButton("cold", "Frío", icon = "❄️"),
                CommunicationButton("good", "Bueno", icon = "⭐")
            )
        ),
        CommunicationBoard(
            id = "social", title = "Social", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("hello", "Hola", icon = "👋"),
                CommunicationButton("goodbye", "Adiós", icon = "👋"),
                CommunicationButton("please_social", "Por favor", icon = "🙏"),
                CommunicationButton("thank_you", "Gracias", icon = "❤️"),
                CommunicationButton("sorry", "Perdón", icon = "🤝")
            )
        ),
        CommunicationBoard(
            id = "body", title = "Cuerpo", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("head", "Cabeza", icon = "🙂"),
                CommunicationButton("hand", "Mano", icon = "✋"),
                CommunicationButton("foot", "Pie", icon = "🦶"),
                CommunicationButton("mouth", "Boca", icon = "👄"),
                CommunicationButton("stomach", "Barriga", icon = "🫃")
            )
        ),
        CommunicationBoard(
            id = "time", title = "Tiempo", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("now", "Ahora", icon = "⏱️"),
                CommunicationButton("later", "Luego", icon = "🕒"),
                CommunicationButton("today", "Hoy", icon = "📅"),
                CommunicationButton("tomorrow", "Mañana", icon = "🌅"),
                CommunicationButton("wait", "Esperar", icon = "⌛")
            )
        )
    )

    fun byId(id: String): CommunicationBoard =
        all.firstOrNull { it.id == id } ?: all.first()
}
