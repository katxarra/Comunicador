package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit

enum class ScanMode {
    OFF,
    ROW_COLUMN,
    LINEAR
}

class AccessibilitySettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("ziovo_accessibility_settings", Context.MODE_PRIVATE)

    /** Turn off the old auto scan once after the red focus frame update. */
    fun migrateOldAutoScanToOff() {
        if (prefs.getBoolean("scan_focus_update_applied", false)) return
        prefs.edit {
            putString("scan_mode", ScanMode.OFF.name)
            putBoolean("scan_focus_update_applied", true)
        }
    }

    fun scanMode(): ScanMode {
        val name = prefs.getString("scan_mode", ScanMode.OFF.name) ?: ScanMode.OFF.name
        return runCatching { ScanMode.valueOf(name) }.getOrDefault(ScanMode.OFF)
    }

    fun setScanMode(mode: ScanMode) {
        prefs.edit { putString("scan_mode", mode.name) }
    }

    fun scanIntervalMs(): Long {
        return prefs.getLong("scan_interval_ms", 1500L).coerceIn(500L, 5000L)
    }

    fun setScanIntervalMs(ms: Long) {
        prefs.edit { putLong("scan_interval_ms", ms.coerceIn(500L, 5000L)) }
    }
}
