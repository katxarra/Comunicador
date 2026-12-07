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
                CommunicationButton("needs_board", "Necesidades", targetBoardId = "needs"),
                CommunicationButton("basic_words", "Palabras básicas", targetBoardId = "basics"),
                CommunicationButton("vocabulary_all", "Todo el vocabulario", speech = "Todo el vocabulario", icon = "ABC", visualType = VisualType.EMOJI, targetBoardId = "vocab_root")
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
                CommunicationButton("drinks", "Bebidas", "Bebidas", "🥤", targetBoardId = "drinks"),
                CommunicationButton("food_bread", "Pan", icon = "🥖"),
                CommunicationButton("food_rice", "Arroz", icon = "🍚"),
                CommunicationButton("food_pasta", "Pasta", icon = "🍝"),
                CommunicationButton("food_egg", "Huevo", icon = "🥚"),
                CommunicationButton("food_chicken", "Pollo", icon = "🍗"),
                CommunicationButton("food_cheese", "Queso", icon = "🧀"),
                CommunicationButton("food_yogurt", "Yogur", icon = "🥣"),
                CommunicationButton("food_cookie", "Galleta", icon = "🍪"),
                CommunicationButton("food_pizza", "Pizza", icon = "🍕"),
                CommunicationButton("food_soup", "Sopa", icon = "🍲")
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
                CommunicationButton("water_need", "Agua", icon = "💧"),
                CommunicationButton("need_hungry", "Tengo hambre", speech = "tengo hambre", icon = "🍽️"),
                CommunicationButton("need_thirsty", "Tengo sed", speech = "tengo sed", icon = "🥤"),
                CommunicationButton("need_rest", "Descansar", speech = "descansar", icon = "🛏️"),
                CommunicationButton("need_cold", "Tengo frío", speech = "tengo frío", icon = "🥶"),
                CommunicationButton("need_hot", "Tengo calor", speech = "tengo calor", icon = "🥵"),
                CommunicationButton("need_sick", "Estoy enfermo", speech = "estoy enfermo", icon = "🤒"),
                CommunicationButton("need_break", "Necesito un descanso", speech = "necesito un descanso", icon = "⏸️"),
                CommunicationButton("need_change", "Quiero cambiar", speech = "quiero cambiar", icon = "🔄")
            )
        ),
        CommunicationBoard(
            id = "phrases", title = "Frases", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("please", "Por favor", icon = "🙏"),
                CommunicationButton("thanks", "Gracias", icon = "❤️"),
                CommunicationButton("yes", "Sí", icon = "👍"),
                CommunicationButton("no", "No", icon = "👎"),
                CommunicationButton("phrase_hello", "Hola", icon = "👋"),
                CommunicationButton("phrase_bye", "Adiós", icon = "👋"),
                CommunicationButton("phrase_sorry", "Lo siento", icon = "🙏"),
                CommunicationButton("phrase_your_turn", "Tu turno", icon = "🎯"),
                CommunicationButton("phrase_i_dont_know", "No lo sé", icon = "🤔"),
                CommunicationButton("phrase_please_stop", "Por favor, para", speech = "por favor, para", icon = "✋")
            )
        ),
        CommunicationBoard(
            id = "basics", title = "Palabras básicas", parentBoardId = "home",
            buttons = listOf(
                CommunicationButton("basic_now", "Ahora", icon = "⏱️"),
                CommunicationButton("basic_later", "Después", icon = "➡️"),
                CommunicationButton("basic_again", "Otra vez", icon = "🔁"),
                CommunicationButton("basic_finished", "Terminado", icon = "✅"),
                CommunicationButton("basic_wait", "Espera", icon = "✋"),
                CommunicationButton("basic_look", "Mira", icon = "👀"),
                CommunicationButton("basic_like", "Me gusta", icon = "👍"),
                CommunicationButton("basic_dislike", "No me gusta", icon = "👎"),
                CommunicationButton("basic_different", "Diferente", icon = "🔀"),
                CommunicationButton("basic_big", "Grande", icon = "⬆️"),
                CommunicationButton("basic_small", "Pequeño", icon = "⬇️"),
                CommunicationButton("basic_inside", "Dentro", icon = "📥"),
                CommunicationButton("basic_outside", "Fuera", icon = "📤"),
                CommunicationButton("basic_up", "Arriba", icon = "⬆️"),
                CommunicationButton("basic_down", "Abajo", icon = "⬇️"),
                CommunicationButton("basic_why", "Porque", icon = "❓")
            )
        )
    ) + VocabularyBoardFactory.boards()

    fun byId(id: String): CommunicationBoard =
        all.firstOrNull { it.id == id } ?: all.first()
}
