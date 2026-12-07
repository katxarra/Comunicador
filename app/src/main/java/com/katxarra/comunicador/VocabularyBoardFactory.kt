package com.katxarra.comunicador

/** Builds a compact folder tree that makes the complete pictogram vocabulary reachable. */
object VocabularyBoardFactory {
    private data class Topic(val id: String, val title: String, val icon: String)

    private val topics = listOf(
        Topic("people", "Personas y familia", "👥"),
        Topic("verbs", "Verbos y acciones", "🏃"),
        Topic("food", "Comida y bebida", "🍽️"),
        Topic("health", "Necesidades y salud", "🩺"),
        Topic("daily", "Casa, ropa y rutinas", "🏠"),
        Topic("school", "Escuela y tecnología", "📚"),
        Topic("places", "Lugares y transporte", "🗺️"),
        Topic("nature", "Naturaleza y animales", "🌳"),
        Topic("feelings", "Emociones y conceptos", "💭"),
        Topic("social", "Preguntas y expresiones", "💬"),
        Topic("leisure", "Ocio y deportes", "⚽")
    )

    private val categoryTitles = mapOf(
        "personas" to "Pronombres y personas",
        "familia" to "Familia",
        "personas_social" to "Personas y profesiones",
        "acciones" to "Acciones básicas",
        "acciones2" to "Movimiento",
        "acciones3" to "Comunicación",
        "acciones4" to "Acciones con objetos",
        "acciones5" to "Tareas y aprendizaje",
        "acciones6" to "Desplazamientos",
        "necesidades" to "Necesidades",
        "necesidades2" to "Bienestar",
        "comida" to "Comida",
        "comida2" to "Alimentos",
        "fruta" to "Frutas",
        "bebidas" to "Bebidas",
        "casa" to "Casa",
        "casa2" to "Habitaciones y objetos de casa",
        "ropa" to "Ropa",
        "colegio" to "Colegio",
        "lugares" to "Lugares",
        "lugares2" to "Edificios y espacios",
        "transporte" to "Transporte",
        "objetos" to "Objetos cotidianos",
        "objetos2" to "Más objetos",
        "animales" to "Animales",
        "animales2" to "Más animales",
        "naturaleza" to "Naturaleza",
        "cuerpo" to "Cuerpo",
        "cuerpo2" to "Partes del cuerpo",
        "emociones" to "Emociones",
        "emociones2" to "Más emociones",
        "tiempo" to "Tiempo",
        "preguntas" to "Palabras para preguntar",
        "social" to "Expresiones sociales",
        "calificadores" to "Descripciones",
        "calificadores2" to "Otras descripciones",
        "cantidad" to "Cantidad",
        "colores" to "Colores",
        "formas" to "Formas y posiciones",
        "rutinas" to "Rutinas",
        "salud" to "Salud",
        "seguridad" to "Seguridad",
        "tecnologia" to "Tecnología",
        "ocio" to "Ocio",
        "viaje" to "Viajes",
        "compras" to "Compras",
        "hogar" to "Tareas del hogar",
        "exterior" to "Al aire libre",
        "acciones7" to "Comunicación y relaciones",
        "acciones8" to "Expresar emociones",
        "acciones9" to "Movimiento y coordinación",
        "acciones10" to "Tecnología y dispositivos",
        "acciones11" to "Comer y cocinar",
        "acciones12" to "Vestirse y arreglarse",
        "acciones13" to "Aprendizaje y matemáticas",
        "acciones14" to "Conducir y viajar",
        "acciones15" to "Tareas del hogar",
        "acciones16" to "Acciones del cuerpo",
        "acciones17" to "Cambios y procesos",
        "acciones18" to "Planificar y resolver",
        "comida3" to "Más alimentos",
        "transporte2" to "Otros transportes",
        "emociones3" to "Emociones complejas",
        "colegio2" to "Material escolar",
        "animales3" to "Animales salvajes",
        "deportes" to "Deportes y ejercicio",
        "tecnologia2" to "Dispositivos tecnológicos",
        "hogar2" to "Limpieza y objetos del hogar",
        "tiempo2" to "Unidades y momentos del tiempo",
        "social2" to "Conversación y cortesía",
        "ropa2" to "Más prendas de vestir",
        "naturaleza2" to "Clima y paisajes",
        "ocio2" to "Juegos y pasatiempos"
    )

    private fun topicFor(category: String): String = when {
        category in setOf("personas", "familia", "personas_social") -> "people"
        category.startsWith("acciones") || category.startsWith("verbos") -> "verbs"
        category in setOf("comida", "comida2", "comida3", "fruta", "bebidas") -> "food"
        category.startsWith("necesidades") || category.startsWith("salud") ||
            category.startsWith("cuerpo") || category == "seguridad" -> "health"
        category in setOf("casa", "casa2", "hogar", "hogar2", "ropa", "ropa2", "rutinas") -> "daily"
        category.startsWith("colegio") || category.startsWith("tecnologia") ||
            category.startsWith("objetos") -> "school"
        category.startsWith("lugares") || category.startsWith("transporte") ||
            category == "viaje" || category == "exterior" -> "places"
        category.startsWith("animales") || category.startsWith("naturaleza") -> "nature"
        category.startsWith("emociones") || category.startsWith("calificadores") ||
            category in setOf("tiempo", "tiempo2", "cantidad", "colores", "formas") -> "feelings"
        category.startsWith("social") || category == "preguntas" -> "social"
        category.startsWith("ocio") || category == "deportes" -> "leisure"
        else -> "social"
    }

    private fun safeId(value: String) = value.replace(Regex("[^A-Za-z0-9_-]"), "_")

    private fun categoryTitle(category: String): String = categoryTitles[category]
        ?: category.replace(Regex("(\\D)(\\d+)")) { match ->
            "${match.groupValues[1]} ${match.groupValues[2]}"
        }.replaceFirstChar { it.uppercase() }

    fun boards(): List<CommunicationBoard> {
        val wordsByCategory = PictogramLibrary.options
            .distinctBy { it.label.trim().lowercase() }
            .groupBy { it.category }
        val categoriesByTopic = wordsByCategory.keys.groupBy(::topicFor)

        val root = CommunicationBoard(
            id = "vocab_root",
            title = "Todo el vocabulario",
            buttons = topics.filter { categoriesByTopic[it.id].orEmpty().isNotEmpty() }.map { topic ->
                CommunicationButton(
                    id = "vocab_topic_${topic.id}",
                    label = topic.title,
                    icon = topic.icon,
                    visualType = VisualType.EMOJI,
                    targetBoardId = "vocab_topic_${topic.id}"
                )
            }
        )

        val topicBoards = topics.mapNotNull { topic ->
            val categories = categoriesByTopic[topic.id].orEmpty().sorted()
            if (categories.isEmpty()) return@mapNotNull null
            CommunicationBoard(
                id = "vocab_topic_${topic.id}",
                title = topic.title,
                parentBoardId = "vocab_root",
                buttons = categories.map { category ->
                    CommunicationButton(
                        id = "vocab_folder_${safeId(category)}",
                        label = categoryTitle(category),
                        icon = "📁",
                        visualType = VisualType.EMOJI,
                        targetBoardId = "vocab_category_${safeId(category)}"
                    )
                }
            )
        }

        val categoryBoards = wordsByCategory.toSortedMap().map { (category, options) ->
            val topicId = topicFor(category)
            CommunicationBoard(
                id = "vocab_category_${safeId(category)}",
                title = categoryTitle(category),
                parentBoardId = "vocab_topic_$topicId",
                buttons = options.map { option ->
                    CommunicationButton(
                        id = "vocab_word_${safeId(option.id)}",
                        label = option.label,
                        speech = option.label,
                        icon = "💬",
                        visualType = VisualType.PICTOGRAM,
                        visualRef = option.id
                    )
                }
            )
        }

        return listOf(root) + topicBoards + categoryBoards
    }
}
