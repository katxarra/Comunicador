package com.katxarra.comunicador

data class PictogramOption(
    val id: String,
    val label: String,
    val drawableName: String
)

object PictogramLibrary {
    val options = listOf(
        PictogramOption("person", "Persona", "pictogram_person"),
        PictogramOption("home", "Casa", "pictogram_home"),
        PictogramOption("food", "Comida", "pictogram_food"),
        PictogramOption("drink", "Bebida", "pictogram_drink"),
        PictogramOption("action", "Acción", "pictogram_action"),
        PictogramOption("happy", "Feliz", "pictogram_happy"),
        PictogramOption("sad", "Triste", "pictogram_sad"),
        PictogramOption("help", "Ayuda", "pictogram_help")
    )

    fun drawableId(option: PictogramOption): Int =
        when (option.drawableName) {
            "pictogram_person" -> R.drawable.pictogram_person
            "pictogram_home" -> R.drawable.pictogram_home
            "pictogram_food" -> R.drawable.pictogram_food
            "pictogram_drink" -> R.drawable.pictogram_drink
            "pictogram_action" -> R.drawable.pictogram_action
            "pictogram_happy" -> R.drawable.pictogram_happy
            "pictogram_sad" -> R.drawable.pictogram_sad
            "pictogram_help" -> R.drawable.pictogram_help
            else -> 0
        }
}
