package com.katxarra.comunicador

import android.content.Context
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Base64
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

class SecuritySettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_security", Context.MODE_PRIVATE)
    private val secureRandom = SecureRandom()

    fun isLockEnabled(): Boolean = prefs.getBoolean("edit_lock_enabled", false)

    fun hasPin(): Boolean = !prefs.getString(PIN_KEY, null).isNullOrBlank()

    fun setLockEnabled(enabled: Boolean) {
        prefs.edit().putBoolean("edit_lock_enabled", enabled).apply()
    }

    /** Saves a salted PBKDF2 hash instead of a fast, unsalted hash of the short PIN. */
    fun setPin(pin: String) {
        require(isValidPin(pin)) { "PIN must contain 4 to 8 digits." }

        val salt = ByteArray(SALT_BYTES).also(secureRandom::nextBytes)
        val hash = derivePinHash(pin, salt, ITERATIONS)
        val record = listOf(
            HASH_PREFIX,
            ITERATIONS.toString(),
            Base64.getEncoder().withoutPadding().encodeToString(salt),
            Base64.getEncoder().withoutPadding().encodeToString(hash)
        ).joinToString(":")

        prefs.edit().putString(PIN_KEY, record).apply()
    }

    fun verifyPin(pin: String): Boolean {
        if (!isValidPin(pin)) return false
        val stored = prefs.getString(PIN_KEY, null) ?: return false

        if (stored.startsWith("$HASH_PREFIX:")) {
            return verifyPbkdf2Record(stored, pin)
        }

        // Upgrade PINs written by the original version (plain SHA-256, without a salt).
        val matchesLegacyHash = MessageDigest.isEqual(
            stored.toByteArray(StandardCharsets.US_ASCII),
            legacyHash(pin).toByteArray(StandardCharsets.US_ASCII)
        )
        if (matchesLegacyHash) setPin(pin)
        return matchesLegacyHash
    }

    private fun verifyPbkdf2Record(record: String, pin: String): Boolean {
        val parts = record.split(':')
        if (parts.size != 4 || parts[0] != HASH_PREFIX) return false

        val iterations = parts[1].toIntOrNull() ?: return false
        if (iterations !in MIN_ITERATIONS..MAX_ITERATIONS) return false

        return runCatching {
            val salt = Base64.getDecoder().decode(parts[2])
            val expectedHash = Base64.getDecoder().decode(parts[3])
            if (salt.size != SALT_BYTES || expectedHash.size != HASH_BYTES) {
                false
            } else {
                MessageDigest.isEqual(expectedHash, derivePinHash(pin, salt, iterations))
            }
        }.getOrDefault(false)
    }

    private fun derivePinHash(pin: String, salt: ByteArray, iterations: Int): ByteArray {
        val spec = PBEKeySpec(pin.toCharArray(), salt, iterations, HASH_BYTES * 8)
        return try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                .generateSecret(spec)
                .encoded
        } finally {
            spec.clearPassword()
        }
    }

    private fun legacyHash(value: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest(value.toByteArray())
            .joinToString("") { "%02x".format(it) }

    private fun isValidPin(pin: String): Boolean =
        pin.length in MIN_PIN_LENGTH..MAX_PIN_LENGTH && pin.all { it.isDigit() }

    private companion object {
        const val PIN_KEY = "edit_pin_hash"
        const val HASH_PREFIX = "pbkdf2-sha256"
        const val ITERATIONS = 120_000
        const val MIN_ITERATIONS = 100_000
        const val MAX_ITERATIONS = 500_000
        const val SALT_BYTES = 16
        const val HASH_BYTES = 32
        const val MIN_PIN_LENGTH = 4
        const val MAX_PIN_LENGTH = 8
    }
}
