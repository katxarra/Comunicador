package com.katxarra.comunicador

import android.content.Context
import java.security.MessageDigest

class SecuritySettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_security", Context.MODE_PRIVATE)

    fun isLockEnabled(): Boolean = prefs.getBoolean("edit_lock_enabled", false)

    fun hasPin(): Boolean = !prefs.getString("edit_pin_hash", null).isNullOrBlank()

    fun setLockEnabled(enabled: Boolean) {
        prefs.edit().putBoolean("edit_lock_enabled", enabled).apply()
    }

    fun setPin(pin: String) {
        prefs.edit().putString("edit_pin_hash", hash(pin)).apply()
    }

    fun verifyPin(pin: String): Boolean =
        prefs.getString("edit_pin_hash", null) == hash(pin)

    private fun hash(value: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest(value.toByteArray())
            .joinToString("") { "%02x".format(it) }
}
