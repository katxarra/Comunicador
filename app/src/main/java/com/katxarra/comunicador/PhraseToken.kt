package com.katxarra.comunicador

enum class WordType {
    WORD,
    VERB,
    PRONOUN,
    NOUN,
    ADJECTIVE,
    PHRASE
}

data class PhraseToken(
    val id: String,
    val text: String,
    val lemma: String = text,
    val type: WordType = WordType.WORD,
    val person: Int? = null,
    val number: Int? = null
)

object PhraseBuilder {
    fun render(tokens: List<PhraseToken>, grammarEnabled: Boolean): String {
        if (!grammarEnabled) return tokens.joinToString(" ") { it.text }

        val subject = tokens.firstOrNull { it.type == WordType.PRONOUN }
        val person = subject?.person ?: 1
        val number = subject?.number ?: 1

        return tokens.joinToString(" ") { token ->
            if (token.type == WordType.VERB) {
                GrammarEngine.apply(
                    token.lemma,
                    GrammarMode.SIMPLE_SPANISH,
                    GrammarContext(person = person, number = number)
                )
            } else {
                token.text
            }
        }
    }
}
