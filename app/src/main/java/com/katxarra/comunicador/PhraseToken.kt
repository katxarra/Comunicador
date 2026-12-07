package com.katxarra.comunicador

enum class WordType {
    WORD, VERB, PRONOUN, NOUN, ADJECTIVE, PHRASE
}

data class PhraseToken(
    val id: String,
    val text: String,
    val lemma: String = text,
    val type: WordType = WordType.WORD,
    val person: Int? = null,
    val number: Int? = null,
    val icon: String = "💬",
    val visualRef: String? = null
)

object PhraseBuilder {
    fun render(tokens: List<PhraseToken>, grammarEnabled: Boolean, profile: UserProfile = UserProfile()): String {
        if (!grammarEnabled) return tokens.joinToString(" ") { it.text }

        val subject = tokens.firstOrNull { it.type == WordType.PRONOUN }
        val person = subject?.person ?: 1
        val number = subject?.number ?: 1

        val mode = if (profile.language == AppLanguage.PORTUGUESE) GrammarMode.SIMPLE_PORTUGUESE else GrammarMode.SIMPLE_SPANISH

        return tokens.joinToString(" ") { token ->
            when (token.type) {
                WordType.VERB -> GrammarEngine.apply(
                    token.lemma,
                    mode,
                    GrammarContext(person = person, number = number, gender = profile.gender, language = profile.language)
                )
                WordType.ADJECTIVE, WordType.WORD -> GrammarEngine.apply(
                    token.text,
                    mode,
                    GrammarContext(person = person, number = number, gender = profile.gender, language = profile.language)
                )
                else -> token.text
            }
        }
    }
}
