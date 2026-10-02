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
        PictogramOption("help", "Ayuda", "pictogram_help"),
        PictogramOption("yes", "Sí", "pictogram_yes"),
        PictogramOption("no", "No", "pictogram_no"),
        PictogramOption("apple", "Manzana", "pictogram_apple"),
        PictogramOption("banana", "Plátano", "pictogram_banana"),
        PictogramOption("school", "Colegio", "pictogram_school"),
        PictogramOption("bathroom", "Baño", "pictogram_bathroom"),
        PictogramOption("eat", "Comer", "pictogram_eat"),
        PictogramOption("sleep", "Dormir", "pictogram_sleep"),
        PictogramOption("go", "Ir", "pictogram_go"),
        PictogramOption("water", "Agua", "pictogram_water"),
        PictogramOption("friend", "Amigo", "pictogram_friend"),
        PictogramOption("help_hand", "Ayudar", "pictogram_help_hand")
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
            "pictogram_help" -> R.drawable.pictogram_help,
            "pictogram_yes" -> R.drawable.pictogram_yes,
            "pictogram_no" -> R.drawable.pictogram_no,
            "pictogram_apple" -> R.drawable.pictogram_apple,
            "pictogram_banana" -> R.drawable.pictogram_banana,
            "pictogram_school" -> R.drawable.pictogram_school,
            "pictogram_bathroom" -> R.drawable.pictogram_bathroom,
            "pictogram_eat" -> R.drawable.pictogram_eat,
            "pictogram_sleep" -> R.drawable.pictogram_sleep,
            "pictogram_go" -> R.drawable.pictogram_go,
            "pictogram_water" -> R.drawable.pictogram_water,
            "pictogram_friend" -> R.drawable.pictogram_friend,
            "pictogram_help_hand" -> R.drawable.pictogram_help_hand
            else -> 0
        }
}
