package com.katxarra.comunicador

import android.content.Context
import androidx.core.content.edit

enum class LicenseTier(val title: String, val price: String) {
    START("Ziovo Start (Gratis)", "0,00 €"),
    FAMILY("Ziovo Family (Licencia Vitalicia)", "59,99 €")
}

class LicenseManager(context: Context) {
    private val prefs = context.getSharedPreferences("ziovo_license", Context.MODE_PRIVATE)

    fun getTier(): LicenseTier {
        val code = prefs.getString("tier", LicenseTier.START.name) ?: LicenseTier.START.name
        return runCatching { LicenseTier.valueOf(code) }.getOrDefault(LicenseTier.START)
    }

    fun setTier(tier: LicenseTier) {
        prefs.edit { putString("tier", tier.name) }
    }

    fun isPro(): Boolean = getTier() == LicenseTier.FAMILY
}
