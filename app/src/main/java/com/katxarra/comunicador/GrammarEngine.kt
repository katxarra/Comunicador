package com.katxarra.comunicador

enum class GrammarMode { OFF, SIMPLE_SPANISH, SIMPLE_PORTUGUESE }

data class GrammarContext(
    val person: Int = 1,
    val number: Int = 1,
    val gender: UserGender = UserGender.MALE,
    val language: AppLanguage = AppLanguage.SPANISH
)

object GrammarEngine {
    private val presentEs = mapOf(
        "querer" to listOf("quiero", "quieres", "quiere", "queremos", "queréis", "quieren"),
        "comer" to listOf("como", "comes", "come", "comemos", "coméis", "comen"),
        "beber" to listOf("bebo", "bebes", "bebe", "bebemos", "bebéis", "beben"),
        "ir" to listOf("voy", "vas", "va", "vamos", "vais", "van"),
        "dormir" to listOf("duermo", "duermes", "duerme", "dormimos", "dormís", "duermen"),
        "ser" to listOf("soy", "eres", "es", "somos", "sois", "son"),
        "estar" to listOf("estoy", "est\u00e1s", "est\u00e1", "estamos", "est\u00e1is", "est\u00e1n"),
        "hacer" to listOf("hago", "haces", "hace", "hacemos", "hac\u00e9is", "hacen"),
        "decir" to listOf("digo", "dices", "dice", "decimos", "dec\u00eds", "dicen"),
        "venir" to listOf("vengo", "vienes", "viene", "venimos", "ven\u00eds", "vienen"),
        "poner" to listOf("pongo", "pones", "pone", "ponemos", "pon\u00e9is", "ponen"),
        "salir" to listOf("salgo", "sales", "sale", "salimos", "sal\u00eds", "salen"),
        "dar" to listOf("doy", "das", "da", "damos", "dais", "dan"),
        "o\u00edr" to listOf("oigo", "oyes", "oye", "o\u00edmos", "o\u00eds", "oyen"),
        "sentir" to listOf("siento", "sientes", "siente", "sentimos", "sent\u00eds", "sienten"),
        "jugar" to listOf("juego", "juegas", "juega", "jugamos", "jug\u00e1is", "juegan"),
        "pedir" to listOf("pido", "pides", "pide", "pedimos", "ped\u00eds", "piden"),
        "elegir" to listOf("elijo", "eliges", "elige", "elegimos", "eleg\u00eds", "eligen"),
        "seguir" to listOf("sigo", "sigues", "sigue", "seguimos", "segu\u00eds", "siguen"),
        "re\u00edr" to listOf("r\u00edo", "r\u00edes", "r\u00ede", "re\u00edmos", "re\u00eds", "r\u00eden"),
        "sonre\u00edr" to listOf("sonr\u00edo", "sonr\u00edes", "sonr\u00ede", "sonre\u00edmos", "sonre\u00eds", "sonr\u00eden"),
        "conducir" to listOf("conduzco", "conduces", "conduce", "conducimos", "conduc\u00eds", "conducen"),
        "conocer" to listOf("conozco", "conoces", "conoce", "conocemos", "conoc\u00e9is", "conocen"),
        "parecer" to listOf("parezco", "pareces", "parece", "parecemos", "parec\u00e9is", "parecen"),
        "agradecer" to listOf("agradezco", "agradeces", "agradece", "agradecemos", "agradec\u00e9is", "agradecen"),
        "gustar" to listOf("gusta", "gusta", "gusta", "gusta", "gusta", "gusta"),
        "morder" to listOf("muerdo", "muerdes", "muerde", "mordemos", "mord\u00e9is", "muerden"),
        "probar" to listOf("pruebo", "pruebas", "prueba", "probamos", "prob\u00e1is", "prueban"),
        "contar" to listOf("cuento", "cuentas", "cuenta", "contamos", "cont\u00e1is", "cuentan"),
        "volver" to listOf("vuelvo", "vuelves", "vuelve", "volvemos", "volv\u00e9is", "vuelven"),
        "comenzar" to listOf("comienzo", "comienzas", "comienza", "comenzamos", "comenz\u00e1is", "comienzan"),
        "empezar" to listOf("empiezo", "empiezas", "empieza", "empezamos", "empez\u00e1is", "empiezan")
    )

    private val presentPt = mapOf(
        "querer" to listOf("quero", "queres", "quer", "queremos", "quereis", "querem"),
        "comer" to listOf("como", "comes", "come", "comemos", "comeis", "comem"),
        "beber" to listOf("bebo", "bebes", "bebe", "bebemos", "beis", "bebem"),
        "ir" to listOf("vou", "vais", "vai", "vamos", "ides", "vão"),
        "dormir" to listOf("durmo", "dormes", "dorme", "dormimos", "dormis", "dormem"),
        "ser" to listOf("sou", "\u00e9s", "\u00e9", "somos", "sois", "s\u00e3o"),
        "estar" to listOf("estou", "est\u00e1s", "est\u00e1", "estamos", "estais", "est\u00e3o"),
        "ter" to listOf("tenho", "tens", "tem", "temos", "tendes", "t\u00eam"),
        "fazer" to listOf("fa\u00e7o", "fazes", "faz", "fazemos", "fazeis", "fazem"),
        "dizer" to listOf("digo", "dizes", "diz", "dizemos", "dizeis", "dizem"),
        "vir" to listOf("venho", "vens", "vem", "vimos", "vindes", "v\u00eam"),
        "p\u00f4r" to listOf("ponho", "p\u00f5es", "p\u00f5e", "pomos", "pondes", "p\u00f5em"),
        "dar" to listOf("dou", "d\u00e1s", "d\u00e1", "damos", "dais", "d\u00e3o"),
        "saber" to listOf("sei", "sabes", "sabe", "sabemos", "sabeis", "sabem")
    )

    private val adjectivesEs = mapOf(
        "contento" to ("contento" to "contenta"),
        "cansado" to ("cansado" to "cansada"),
        "enfadado" to ("enfadado" to "enfadada"),
        "lindo" to ("lindo" to "linda"),
        "guapo" to ("guapo" to "guapa")
    )

    private val adjectivesPt = mapOf(
        "lindo" to ("lindo" to "linda"),
        "cansado" to ("cansado" to "cansada"),
        "zangado" to ("zangado" to "zangada"),
        "contente" to ("contente" to "contente")
    )

    fun apply(text: String, mode: GrammarMode, context: GrammarContext = GrammarContext()): String {
        if (mode == GrammarMode.OFF) return text
        val trimmed = text.trim().lowercase()
        val reflexive = trimmed.endsWith("se")
        val infinitive = if (reflexive) trimmed.dropLast(2) else trimmed

        // 1. Verbos en presente según idioma
        val explicitForms = if (context.language == AppLanguage.PORTUGUESE) presentPt[infinitive] else presentEs[infinitive]
        val verbForms = explicitForms ?: regularPresent(infinitive, context.language)
        if (verbForms != null) {
            val personIndex = (context.person - 1).coerceIn(0, 2)
            val numberOffset = if (context.number == 2) 3 else 0
            val form = verbForms[personIndex + numberOffset]
            if (!reflexive) return form
            val pronouns = if (context.language == AppLanguage.PORTUGUESE) {
                listOf("me", "te", "se", "nos", "vos", "se")
            } else {
                listOf("me", "te", "se", "nos", "os", "se")
            }
            return "${pronouns[personIndex + numberOffset]} $form"
        }

        // 2. Concordancia de género para adjetivos (ej: chico "Eu sou lindo" vs chica "Eu sou linda")
        if (context.gender == UserGender.FEMALE) {
            val adjPair = if (context.language == AppLanguage.PORTUGUESE) adjectivesPt[trimmed] else adjectivesEs[trimmed]
            if (adjPair != null) {
                return adjPair.second
            }
        }

        return text
    }

    private fun regularPresent(verb: String, language: AppLanguage): List<String>? {
        val ending = when {
            verb.endsWith("ar") -> "ar"
            verb.endsWith("er") -> "er"
            verb.endsWith("ir") -> "ir"
            else -> return null
        }
        val stem = verb.dropLast(2)
        val forms = when (language) {
            AppLanguage.PORTUGUESE -> when (ending) {
                "ar" -> listOf("o", "as", "a", "amos", "ais", "am")
                "er" -> listOf("o", "es", "e", "emos", "eis", "em")
                else -> listOf("o", "es", "e", "imos", "is", "em")
            }
            AppLanguage.SPANISH -> when (ending) {
                "ar" -> listOf("o", "as", "a", "amos", "\u00e1is", "an")
                "er" -> listOf("o", "es", "e", "emos", "\u00e9is", "en")
                else -> listOf("o", "es", "e", "imos", "\u00eds", "en")
            }
            else -> return null
        }
        return forms.map { stem + it }
    }
}
