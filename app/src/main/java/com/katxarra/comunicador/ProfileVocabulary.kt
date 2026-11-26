package com.katxarra.comunicador

/**
 * Applies grammatical gender to common adjective vocabulary while preserving
 * the button id and icon. Neutral profiles keep the authored wording.
 */
fun CommunicationButton.withProfileGender(
    gender: GrammaticalGender,
    language: String
): CommunicationButton {
    if (gender == GrammaticalGender.NEUTRAL) return this
    val feminine = gender == GrammaticalGender.FEMININE
    val forms = when (language) {
        "pt" -> mapOf(
            "happy" to ("feliz" to "feliz"),
            "sad" to ("triste" to "triste"),
            "angry" to ("zangado" to "zangada"),
            "tired" to ("cansado" to "cansada")
        )
        "es" -> mapOf(
            "happy" to ("feliz" to "feliz"),
            "sad" to ("triste" to "triste"),
            "angry" to ("enfadado" to "enfadada"),
            "tired" to ("cansado" to "cansada")
        )
        else -> emptyMap()
    }
    val pair = forms[id] ?: return this
    val value = if (feminine) pair.second else pair.first
    return copy(label = value.replaceFirstChar { it.uppercase() }, speech = value)
}
