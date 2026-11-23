package com.katxarra.comunicador

import android.content.Context
import android.util.Base64
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

/**
 * Local caregiver PIN storage.
 *
 * New PINs use PBKDF2-HMAC-SHA256 with a random 128-bit salt.
 * Older SHA-256-only PIN hashes are upgraded after a successful verification.
 * Five failed attempts trigger a persisted one-minute cooldown.
 */
class SecuritySettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_security", Context.MODE_PRIVATE)

    fun isLockEnabled(): Boolean = prefs.getBoolean("edit_lock_enabled", false)

    fun hasPin(): Boolean = !prefs.getString("edit_pin_hash", null).isNullOrBlank()

    fun setLockEnabled(enabled: Boolean) {
        prefs.edit().putBoolean("edit_lock_enabled", enabled).apply()
    }

    fun setPin(pin: String) {
        require(pin.length in 4..8 && pin.all(Char::isDigit)) { "PIN must contain 4–8 digits." }
        val salt = ByteArray(SALT_BYTES).also(SecureRandom()::nextBytes)
        val hash = derive(pin, salt)
        prefs.edit()
            .putString(KEY_HASH, Base64.encodeToString(hash, Base64.NO_WRAP))
            .putString(KEY_SALT, Base64.encodeToString(salt, Base64.NO_WRAP))
            .putInt(KEY_FAILURES, 0)
            .remove(KEY_LOCK_UNTIL)
            .apply()
    }

    @Synchronized
    fun verifyPin(pin: String): Boolean {
        val now = System.currentTimeMillis()
        val lockUntil = prefs.getLong(KEY_LOCK_UNTIL, 0L)
        if (now < lockUntil) return false
        if (pin.length !in 4..8 || !pin.all(Char::isDigit)) return recordFailure()

        val storedHash = prefs.getString(KEY_HASH, null) ?: return false
        val saltText = prefs.getString(KEY_SALT, null)

        val valid = if (saltText.isNullOrBlank()) {
            // Backwards-compatible migration from the prototype's unsalted SHA-256.
            val legacy = MessageDigest.getInstance("SHA-256")
                .digest(pin.toByteArray(Charsets.UTF_8))
                .joinToString("") { "%02x".format(it) }
            storedHash == legacy
        } else {
            val salt = Base64.decode(saltText, Base64.NO_WRAP)
            val expected = Base64.decode(storedHash, Base64.NO_WRAP)
            MessageDigest.isEqual(expected, derive(pin, salt))
        }

        if (valid) {
            if (saltText.isNullOrBlank()) setPin(pin)
            prefs.edit().putInt(KEY_FAILURES, 0).remove(KEY_LOCK_UNTIL).apply()
            return true
        }
        return recordFailure()
    }

    fun remainingLockoutMillis(): Long =
        (prefs.getLong(KEY_LOCK_UNTIL, 0L) - System.currentTimeMillis()).coerceAtLeast(0L)

    private fun recordFailure(): Boolean {
        val failures = prefs.getInt(KEY_FAILURES, 0) + 1
        val editor = prefs.edit().putInt(KEY_FAILURES, failures)
        if (failures >= MAX_FAILURES) {
            editor.putLong(KEY_LOCK_UNTIL, System.currentTimeMillis() + LOCKOUT_MS)
                .putInt(KEY_FAILURES, 0)
        }
        editor.apply()
        return false
    }

    private fun derive(pin: String, salt: ByteArray): ByteArray {
        val spec = PBEKeySpec(pin.toCharArray(), salt, ITERATIONS, KEY_BITS)
        return try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                .generateSecret(spec).encoded
        } finally {
            spec.clearPassword()
        }
    }

    private companion object {
        const val KEY_HASH = "edit_pin_hash"
        const val KEY_SALT = "edit_pin_salt"
        const val KEY_FAILURES = "pin_failed_attempts"
        const val KEY_LOCK_UNTIL = "pin_lock_until"
        const val SALT_BYTES = 16
        const val ITERATIONS = 120_000
        const val KEY_BITS = 256
        const val MAX_FAILURES = 5
        const val LOCKOUT_MS = 60_000L
    }
}
