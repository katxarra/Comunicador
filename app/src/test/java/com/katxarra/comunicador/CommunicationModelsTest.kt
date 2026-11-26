package com.katxarra.comunicador

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CommunicationModelsTest {
    @Test
    fun homeBoardContainsAllTenPrimaryCategoryFolders() {
        val home = DefaultBoards.byId("home")
        val categoryIds = setOf(
            "food", "places", "people", "actions", "emotions",
            "things", "describing", "social", "body", "time"
        )

        val folderTargets = home.buttons.mapNotNull { it.targetBoardId }.toSet()

        assertTrue(folderTargets.containsAll(categoryIds))
        categoryIds.forEach { id ->
            assertNotNull("Missing category board: $id", DefaultBoards.all.firstOrNull { it.id == id })
        }
    }

    @Test
    fun everyHomeFolderResolvesToAnExistingBoard() {
        val home = DefaultBoards.byId("home")
        val boardIds = DefaultBoards.all.map { it.id }.toSet()

        home.buttons.mapNotNull { it.targetBoardId }.forEach { target ->
            assertTrue("Folder target '$target' must resolve to a board", target in boardIds)
        }
    }

    @Test
    fun spanishGrammarConjugatesSupportedInfinitives() {
        assertEquals("quiero", GrammarEngine.apply("querer", GrammarMode.SIMPLE_SPANISH))
        assertEquals(
            "coméis",
            GrammarEngine.apply("comer", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 2, number = 2))
        )
    }

    @Test
    fun spanishGrammarConjugatesAdditionalCommonVerbs() {
        assertEquals("puedo", GrammarEngine.apply("poder", GrammarMode.SIMPLE_SPANISH))
        assertEquals("necesito", GrammarEngine.apply("necesitar", GrammarMode.SIMPLE_SPANISH))
        assertEquals(
            "tienen",
            GrammarEngine.apply("tener", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 3, number = 2))
        )
        assertEquals("hago", GrammarEngine.apply("hacer", GrammarMode.SIMPLE_SPANISH))
    }


    @Test
    fun spanishGrammarConjugatesRegularArErAndIrVerbs() {
        assertEquals("hablo", GrammarEngine.apply("hablar", GrammarMode.SIMPLE_SPANISH))
        assertEquals(
            "aprendéis",
            GrammarEngine.apply("aprender", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 2, number = 2))
        )
        assertEquals(
            "vivimos",
            GrammarEngine.apply("vivir", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 1, number = 2))
        )
    }


    @Test
    fun spanishGrammarConjugatesMoreCommonIrregularVerbs() {
        assertEquals("soy", GrammarEngine.apply("ser", GrammarMode.SIMPLE_SPANISH))
        assertEquals("estás", GrammarEngine.apply("estar", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 2)))
        assertEquals("vienen", GrammarEngine.apply("venir", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 3, number = 2)))
        assertEquals("salgo", GrammarEngine.apply("salir", GrammarMode.SIMPLE_SPANISH))
        assertEquals("decimos", GrammarEngine.apply("decir", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 1, number = 2)))
        assertEquals("pone", GrammarEngine.apply("poner", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 3)))
        assertEquals("juegas", GrammarEngine.apply("jugar", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 2)))
        assertEquals("piden", GrammarEngine.apply("pedir", GrammarMode.SIMPLE_SPANISH, GrammarContext(person = 3, number = 2)))
    }

    @Test
    fun spanishGrammarLeavesUnknownNonVerbsUnchanged() {
        assertEquals("casa", GrammarEngine.apply("casa", GrammarMode.SIMPLE_SPANISH))
    }

    @Test
    fun grammarOffPreservesConfiguredText() {
        assertEquals("querer", GrammarEngine.apply("querer", GrammarMode.OFF))
    }

    @Test
    fun phraseBuilderConjugatesVerbUsingSelectedPronoun() {
        val tokens = listOf(
            PhraseToken("pronoun_you_plural", "vosotros", type = WordType.PRONOUN, person = 2, number = 2),
            PhraseToken("eat", "comer", lemma = "comer", type = WordType.VERB)
        )
        assertEquals("vosotros coméis", PhraseBuilder.render(tokens, grammarEnabled = true))
    }

    @Test
    fun phraseBuilderKeepsVerbInInfinitiveAfterQuerer() {
        val tokens = listOf(
            PhraseToken("pronoun_i", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("want_action", "querer", lemma = "querer", type = WordType.VERB),
            PhraseToken("drink_action", "beber", lemma = "beber", type = WordType.VERB)
        )
        assertEquals("yo quiero beber", PhraseBuilder.render(tokens, grammarEnabled = true))
    }

    @Test
    fun phraseBuilderKeepsVerbInInfinitiveAfterPoderAndNecesitar() {
        val canDrink = listOf(
            PhraseToken("pronoun_i", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("can_action", "poder", lemma = "poder", type = WordType.VERB),
            PhraseToken("drink_action", "beber", lemma = "beber", type = WordType.VERB)
        )
        val needToEat = listOf(
            PhraseToken("pronoun_i", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("need_action", "necesitar", lemma = "necesitar", type = WordType.VERB),
            PhraseToken("eat", "comer", lemma = "comer", type = WordType.VERB)
        )
        assertEquals("yo puedo beber", PhraseBuilder.render(canDrink, grammarEnabled = true))
        assertEquals("yo necesito comer", PhraseBuilder.render(needToEat, grammarEnabled = true))
    }


    @Test
    fun phraseBuilderPlacesSelectedSubjectBeforePreviouslySelectedVerb() {
        val tokens = listOf(
            PhraseToken("want_action", "querer", lemma = "querer", type = WordType.VERB),
            PhraseToken("pronoun_i", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("drink_action", "beber", lemma = "beber", type = WordType.VERB)
        )
        assertEquals("yo quiero beber", PhraseBuilder.render(tokens, grammarEnabled = true))
        // Rendering must not mutate the visual phrase-token sequence.
        assertEquals(listOf("want_action", "pronoun_i", "drink_action"), tokens.map { it.id })
    }

    @Test
    fun phraseBuilderMovesOnlyTheSelectedSubjectWhenIdsAreDuplicated() {
        val tokens = listOf(
            PhraseToken("shared", "querer", lemma = "querer", type = WordType.VERB),
            PhraseToken("shared", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("shared", "beber", lemma = "beber", type = WordType.VERB)
        )

        assertEquals("yo quiero beber", PhraseBuilder.render(tokens, grammarEnabled = true))
        assertEquals(3, tokens.size)
    }

    @Test
    fun phraseBuilderLeavesConfiguredWordsUntouchedWhenGrammarIsOff() {
        val tokens = listOf(
            PhraseToken("pronoun_i", "yo", type = WordType.PRONOUN, person = 1, number = 1),
            PhraseToken("want_action", "querer", lemma = "querer", type = WordType.VERB)
        )
        assertEquals("yo querer", PhraseBuilder.render(tokens, grammarEnabled = false))
    }

    @Test
    fun englishLocalizationKeepsBoardIdsAndTranslatesLabelsAndSpeech() {
        val home = DefaultBoards.byId("home").localized("en")
        assertEquals("Home", home.title)
        val want = home.buttons.first { it.id == "want_action" }
        assertEquals("Want", want.label)
        assertEquals("want", want.speech)
        assertEquals("want_action", want.id)
    }

    @Test
    fun spanishLocalizationPreservesOriginalBoardContent() {
        val home = DefaultBoards.byId("home").localized("es")
        assertEquals("Inicio", home.title)
        assertEquals("Quiero", home.buttons.first { it.id == "want_action" }.label)
    }
}
