package com.katxarra.comunicador

import org.junit.Assert.assertEquals
import org.junit.Test

class PhraseBuilderTest {
    @Test
    fun disabledGrammarKeepsConfiguredWordsUnchanged() {
        val tokens = listOf(
            PhraseToken("subject", "yo", type = WordType.PRONOUN, person = 1),
            PhraseToken("want", "querer", lemma = "querer", type = WordType.VERB)
        )

        assertEquals("yo querer", PhraseBuilder.render(tokens, grammarEnabled = false))
    }

    @Test
    fun conjugatesVerbForSelectedSingularSubject() {
        val tokens = listOf(
            PhraseToken("subject", "tú", type = WordType.PRONOUN, person = 2),
            PhraseToken("eat", "comer", lemma = "comer", type = WordType.VERB)
        )

        assertEquals("tú comes", PhraseBuilder.render(tokens, grammarEnabled = true))
    }

    @Test
    fun conjugatesVerbForSelectedPluralSubject() {
        val tokens = listOf(
            PhraseToken("subject", "nosotros", type = WordType.PRONOUN, person = 1, number = 2),
            PhraseToken("want", "querer", lemma = "querer", type = WordType.VERB)
        )

        assertEquals("nosotros queremos", PhraseBuilder.render(tokens, grammarEnabled = true))
    }

    @Test
    fun unknownVerbsKeepTheirConfiguredText() {
        val tokens = listOf(
            PhraseToken("subject", "yo", type = WordType.PRONOUN, person = 1),
            PhraseToken("jump", "saltar", lemma = "saltar", type = WordType.VERB)
        )

        assertEquals("yo saltar", PhraseBuilder.render(tokens, grammarEnabled = true))
    }
}
