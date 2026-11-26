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
    val number: Int? = null
)

object PhraseBuilder {
    fun render(tokens: List<PhraseToken>, grammarEnabled: Boolean, gender: GrammaticalGender = GrammaticalGender.NEUTRAL, language: String = "es"): String {
        if (!grammarEnabled) return tokens.joinToString(" ") { it.text }

        val subject = tokens.firstOrNull { it.type == WordType.PRONOUN }
        val person = subject?.person ?: 1
        val number = subject?.number ?: 1

        // In Spanish, verbs governed by querer, poder and necesitar stay
        // in the infinitive: "yo quiero beber", not "yo quiero bebo".
        // Keep the previous verb lemma even when a pronoun or other word
        // appears between the governing verb and its complement.
        // A pronoun may be selected after a verb in the AAC grid. Put the
        // selected subject first in the spoken sentence without changing the
        // user's token order or the phrase-bar contents.
        val subjectIndex = tokens.indexOfFirst { it.type == WordType.PRONOUN }
        val orderedTokens = if (subjectIndex >= 0) {
            listOf(tokens[subjectIndex]) + tokens.filterIndexed { index, _ -> index != subjectIndex }
        } else {
            tokens
        }

        var previousVerbLemma: String? = null
        return orderedTokens.joinToString(" ") { token ->
            when (token.type) {
                WordType.VERB -> {
                    val lemma = token.lemma.trim().lowercase()
                    val governedInfinitive = previousVerbLemma in INFINITIVE_COMPLEMENT_GOVERNORS
                    previousVerbLemma = lemma
                    if (governedInfinitive) token.lemma else GrammarEngine.apply(
                        token.lemma,
                        GrammarMode.SIMPLE_SPANISH,
                        GrammarContext(person = person, number = number)
                    )
                }
                WordType.ADJECTIVE -> inflectAdjective(token.text, gender, language)
                else -> token.text
            }
        }
    }

    private fun inflectAdjective(text: String, gender: GrammaticalGender, language: String): String {
        if (gender == GrammaticalGender.NEUTRAL) return text
        val feminine = gender == GrammaticalGender.FEMININE
        val forms = when (language) {
            "pt" -> mapOf(
                "lindo" to ("lindo" to "linda"), "bonito" to ("bonito" to "bonita"),
                "cansado" to ("cansado" to "cansada"), "zangado" to ("zangado" to "zangada"),
                "preocupado" to ("preocupado" to "preocupada"), "animado" to ("animado" to "animada"),
                "assustado" to ("assustado" to "assustada"), "orgulhoso" to ("orgulhoso" to "orgulhosa")
            )
            "es" -> mapOf(
                "guapo" to ("guapo" to "guapa"), "bonito" to ("bonito" to "bonita"),
                "cansado" to ("cansado" to "cansada"), "enfadado" to ("enfadado" to "enfadada"),
                "preocupado" to ("preocupado" to "preocupada"), "contento" to ("contento" to "contenta"),
                "orgulloso" to ("orgulloso" to "orgullosa"), "asustado" to ("asustado" to "asustada")
            )
            else -> emptyMap()
        }
        val pair = forms[text.trim().lowercase()] ?: return text
        return if (feminine) pair.second else pair.first
    }

    private val INFINITIVE_COMPLEMENT_GOVERNORS = setOf(
        "querer", "poder", "necesitar", "deber", "soler"
    )
}
