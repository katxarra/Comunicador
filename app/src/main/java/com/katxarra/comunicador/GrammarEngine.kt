package com.katxarra.comunicador

enum class GrammarMode { OFF, SIMPLE_SPANISH }

data class GrammarContext(
    val person: Int = 1,
    val number: Int = 1
)

object GrammarEngine {
    private val present = mapOf(
        "ser" to listOf("soy", "eres", "es", "somos", "sois", "son"),
        "estar" to listOf("estoy", "estás", "está", "estamos", "estáis", "están"),
        "venir" to listOf("vengo", "vienes", "viene", "venimos", "venís", "vienen"),
        "salir" to listOf("salgo", "sales", "sale", "salimos", "salís", "salen"),
        "decir" to listOf("digo", "dices", "dice", "decimos", "decís", "dicen"),
        "poner" to listOf("pongo", "pones", "pone", "ponemos", "ponéis", "ponen"),
        "jugar" to listOf("juego", "juegas", "juega", "jugamos", "jugáis", "juegan"),
        "pedir" to listOf("pido", "pides", "pide", "pedimos", "pedís", "piden"),
        "querer" to listOf("quiero", "quieres", "quiere", "queremos", "queréis", "quieren"),
        "comer" to listOf("como", "comes", "come", "comemos", "coméis", "comen"),
        "beber" to listOf("bebo", "bebes", "bebe", "bebemos", "bebéis", "beben"),
        "ir" to listOf("voy", "vas", "va", "vamos", "vais", "van"),
        "dormir" to listOf("duermo", "duermes", "duerme", "dormimos", "dormís", "duermen"),
        "tener" to listOf("tengo", "tienes", "tiene", "tenemos", "tenéis", "tienen"),
        "hacer" to listOf("hago", "haces", "hace", "hacemos", "hacéis", "hacen"),
        "poder" to listOf("puedo", "puedes", "puede", "podemos", "podéis", "pueden"),
        "necesitar" to listOf("necesito", "necesitas", "necesita", "necesitamos", "necesitáis", "necesitan"),
        "deber" to listOf("debo", "debes", "debe", "debemos", "debéis", "deben"),
        "soler" to listOf("suelo", "sueles", "suele", "solemos", "soléis", "suelen"),
        "ver" to listOf("veo", "ves", "ve", "vemos", "veis", "ven"),
        "parar" to listOf("paro", "paras", "para", "paramos", "paráis", "paran")
    )

    fun apply(text: String, mode: GrammarMode, context: GrammarContext = GrammarContext()): String {
        if (mode == GrammarMode.OFF) return text
        val infinitive = text.trim().lowercase()
        val person = (context.person - 1).coerceIn(0, 2)
        val numberOffset = if (context.number == 2) 3 else 0
        val forms = present[infinitive] ?: regularPresentForms(infinitive) ?: return text
        return forms[person + numberOffset]
    }

    /**
     * Builds present-tense forms for regular -ar, -er and -ir infinitives.
     * Irregular verbs remain in the explicit table above so we never
     * silently apply a regular pattern to a known irregular verb.
     */
    private fun regularPresentForms(infinitive: String): List<String>? {
        if (infinitive.length < 3) return null
        val stem = infinitive.dropLast(2)
        return when (infinitive.takeLast(2)) {
            "ar" -> listOf(
                "${stem}o", "${stem}as", "${stem}a",
                "${stem}amos", "${stem}áis", "${stem}an"
            )
            "er" -> listOf(
                "${stem}o", "${stem}es", "${stem}e",
                "${stem}emos", "${stem}éis", "${stem}en"
            )
            "ir" -> listOf(
                "${stem}o", "${stem}es", "${stem}e",
                "${stem}imos", "${stem}ís", "${stem}en"
            )
            else -> null
        }
    }
}
