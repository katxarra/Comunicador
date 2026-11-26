package com.katxarra.comunicador

import android.content.Context

enum class GrammaticalGender { FEMININE, MASCULINE, NEUTRAL }

data class UserProfile(
    val displayName: String,
    val age: Int,
    val gender: GrammaticalGender,
    val language: String
)

class UserProfileStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_user_profile", Context.MODE_PRIVATE)

    fun load(): UserProfile? {
        if (!prefs.getBoolean("configured", false)) return null
        val gender = runCatching { GrammaticalGender.valueOf(prefs.getString("gender", "NEUTRAL")!!) }
            .getOrDefault(GrammaticalGender.NEUTRAL)
        return UserProfile(
            displayName = prefs.getString("display_name", "").orEmpty(),
            age = prefs.getInt("age", 8).coerceIn(2, 18),
            gender = gender,
            language = prefs.getString("language", "es") ?: "es"
        )
    }

    fun save(profile: UserProfile) {
        prefs.edit()
            .putBoolean("configured", true)
            .putString("display_name", profile.displayName.trim())
            .putInt("age", profile.age.coerceIn(2, 18))
            .putString("gender", profile.gender.name)
            .putString("language", profile.language)
            .apply()
    }
}
