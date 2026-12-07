package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit

enum class UserGender(val code: String, val labelEs: String, val labelPt: String, val labelEn: String) {
    MALE("male", "Masculino (Chico)", "Masculino (Menino)", "Male (Boy)"),
    FEMALE("female", "Femenino (Chica)", "Feminino (Menina)", "Female (Girl)"),
    NEUTRAL("neutral", "Neutro", "Neutro", "Neutral");

    fun getLabel(lang: AppLanguage): String = when (lang) {
        AppLanguage.PORTUGUESE -> labelPt
        AppLanguage.ENGLISH -> labelEn
        else -> labelEs
    }
}

enum class AppLanguage(val code: String, val label: String) {
    SPANISH("es", "Español"),
    PORTUGUESE("pt", "Português"),
    ENGLISH("en", "English")
}

data class UserProfile(
    val userName: String = "Usuario",
    val age: Int = 8,
    val gender: UserGender = UserGender.MALE,
    val language: AppLanguage = AppLanguage.SPANISH,
    val isCompleted: Boolean = false
)

class UserProfileStore(context: Context) {
    private val prefs = context.getSharedPreferences("ziovo_user_profile", Context.MODE_PRIVATE)

    fun load(): UserProfile {
        val name = prefs.getString("user_name", "Usuario") ?: "Usuario"
        val age = prefs.getInt("age", 8)
        val genderCode = prefs.getString("gender", UserGender.MALE.code)
        val langCode = prefs.getString("language", AppLanguage.SPANISH.code)
        val completed = prefs.getBoolean("onboarding_completed", false)

        val gender = UserGender.entries.firstOrNull { it.code == genderCode } ?: UserGender.MALE
        val language = AppLanguage.entries.firstOrNull { it.code == langCode } ?: AppLanguage.SPANISH

        return UserProfile(userName = name, age = age, gender = gender, language = language, isCompleted = completed)
    }

    fun save(profile: UserProfile) {
        prefs.edit {
            putString("user_name", profile.userName)
            putInt("age", profile.age)
            putString("gender", profile.gender.code)
            putString("language", profile.language.code)
            putBoolean("onboarding_completed", profile.isCompleted)
        }
    }
}
