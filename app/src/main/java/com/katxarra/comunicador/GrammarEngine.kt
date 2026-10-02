package com.katxarra.comunicador

enum class GrammarMode { OFF, SIMPLE_SPANISH }

data class GrammarContext(
    val person: Int = 1,
    val number: Int = 1
)

object GrammarEngine {
    private val present = mapOf(
        "querer" to listOf("quiero", "quieres", "quiere", "queremos", "queréis", "quieren"),
        "comer" to listOf("como", "comes", "come", "comemos", "coméis", "comen"),
        "beber" to listOf("bebo", "bebes", "bebe", "bebemos", "bebéis", "beben"),
        "ir" to listOf("voy", "vas", "va", "vamos", "vais", "van"),
        "dormir" to listOf("duermo", "duermes", "duerme", "dormimos", "dormís", "duermen")
    )

    fun apply(text: String, mode: GrammarMode, context: GrammarContext = GrammarContext()): String {
        if (mode == GrammarMode.OFF) return text
        val forms = present[text.trim().lowercase()] ?: return text
        val person = (context.person - 1).coerceIn(0, 2)
        val numberOffset = if (context.number == 2) 3 else 0
        return forms[person + numberOffset]
    }
}
