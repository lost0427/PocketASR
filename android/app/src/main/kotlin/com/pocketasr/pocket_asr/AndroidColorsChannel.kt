package com.pocketasr.pocket_asr

import android.content.Context
import android.os.Build
import com.materialkolor.dynamiccolor.ColorSpec
import com.materialkolor.dynamiccolor.MaterialDynamicColors
import com.materialkolor.hct.Hct
import com.materialkolor.scheme.DynamicScheme
import com.materialkolor.scheme.SchemeContent
import com.materialkolor.scheme.SchemeExpressive
import com.materialkolor.scheme.SchemeFidelity
import com.materialkolor.scheme.SchemeFruitSalad
import com.materialkolor.scheme.SchemeMonochrome
import com.materialkolor.scheme.SchemeNeutral
import com.materialkolor.scheme.SchemeRainbow
import com.materialkolor.scheme.SchemeTonalSpot
import com.materialkolor.scheme.SchemeVibrant
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

internal object AndroidColorsChannel {
    private const val FALLBACK_SEED = 0xFFFF9CA8.toInt()
    private val colorRoles = MaterialDynamicColors().allDynamicColors().associate { it.name to it() }

    fun install(messenger: BinaryMessenger, context: Context) {
        MethodChannel(
            messenger,
            "pocket_asr/android_colors",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            val variant = call.argument<String>("variant")
            val legacy = call.argument<Boolean>("spec2021") == true
            if (call.method == "swatches") {
                val dark = call.argument<Boolean>("dark") == true
                val amoled = dark && call.argument<Boolean>("amoled") == true
                val seeds = call.argument<List<Number>>("seeds").orEmpty()
                val wallpaper = wallpaperSeed(context, dark) ?: FALLBACK_SEED
                result.success(seeds.map { seed ->
                    val colors = scheme(seed.toInt().takeUnless { it == 0 } ?: wallpaper, variant, dark, legacy)
                    mapOf(
                        "surface" to if (amoled) 0xFF000000.toInt() else colors.surface,
                        "primary" to colors.primary,
                        "onPrimary" to colors.onPrimary,
                        "primaryContainer" to colors.primaryContainer,
                        "tertiaryContainer" to colors.tertiaryContainer,
                    )
                })
                return@setMethodCallHandler
            }
            if (call.method != "palette") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val seed = call.argument<Number>("seed")?.toInt()
            val lightSeed = seed ?: wallpaperSeed(context, dark = false)
            val darkSeed = seed ?: wallpaperSeed(context, dark = true)
            val wallpaperAvailable = seed == null && lightSeed != null && darkSeed != null
            result.success(
                mapOf(
                    "wallpaperAvailable" to wallpaperAvailable,
                    "light" to palette(scheme(lightSeed ?: FALLBACK_SEED, variant, false, legacy)),
                    "dark" to palette(scheme(darkSeed ?: FALLBACK_SEED, variant, true, legacy)),
                ),
            )
        }
    }

    private fun wallpaperSeed(context: Context, dark: Boolean): Int? {
        val resource = when {
            Build.VERSION.SDK_INT >= 34 -> if (dark) {
                android.R.color.system_primary_dark
            } else {
                android.R.color.system_primary_light
            }
            Build.VERSION.SDK_INT >= 31 -> if (dark) {
                android.R.color.system_accent1_200
            } else {
                android.R.color.system_accent1_600
            }
            else -> return null
        }
        return context.getColor(resource)
    }

    private fun scheme(seed: Int, variant: String?, dark: Boolean, useLegacy: Boolean): DynamicScheme {
        val hue = Hct.fromInt(seed)
        val legacy = ColorSpec.SpecVersion.SPEC_2021
        val preferred = if (useLegacy) legacy else ColorSpec.SpecVersion.SPEC_2025
        return when (variant) {
            "neutral" -> SchemeNeutral(hue, dark, 0.0, preferred)
            "vibrant" -> SchemeVibrant(hue, dark, 0.0, preferred)
            "expressive" -> SchemeExpressive(hue, dark, 0.0, preferred)
            "rainbow" -> SchemeRainbow(hue, dark, 0.0, legacy)
            "fruitSalad" -> SchemeFruitSalad(hue, dark, 0.0, legacy)
            "monochrome" -> SchemeMonochrome(hue, dark, 0.0, legacy)
            "fidelity" -> SchemeFidelity(hue, dark, 0.0, legacy)
            "content" -> SchemeContent(hue, dark, 0.0, legacy)
            else -> SchemeTonalSpot(hue, dark, 0.0, preferred)
        }
    }

    private fun palette(scheme: DynamicScheme): Map<String, Int> =
        colorRoles.mapValues { scheme.getArgb(it.value) }
}
