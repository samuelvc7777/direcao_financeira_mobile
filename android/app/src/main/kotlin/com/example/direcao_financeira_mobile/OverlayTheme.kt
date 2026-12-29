package com.example.direcao_financeira_mobile

import android.content.Context
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable

/** Native counterparts of AppPalette for windows that can outlive Flutter. */
internal object OverlayColors {
    val white = 0xFFFFFFFF.toInt()
    val black = 0xFF000000.toInt()
    val background = 0xFF141414.toInt()
    val surface = 0xFF1F1F1F.toInt()
    val edge = 0xFF333333.toInt()
    val muted = 0xFFA6A6A6.toInt()
    val positive = 0xFF3AA76D.toInt()
    val negative = 0xFFF25138.toInt()
    val warning = 0xFFFFC043.toInt()
    val info = 0xFF5B91F5.toInt()
    val purple = 0xFFC084FC.toInt()
    val infoSoft = 0xFF13223D.toInt()
    val danger = 0xFFE11900.toInt()
    val green = 0xFF05944F.toInt()
    val blue = 0xFF276EF1.toInt()
    val violet = 0xFF6B21A8.toInt()
    val lightSurface = 0xFFF6F6F6.toInt()
    val lightEdge = 0xFFE2E2E2.toInt()
    val lightMuted = 0xFF5E5E5E.toInt()
    val greenSurface = 0xFFE6F4EC.toInt()
    val greenBackground = 0xFFA6D7BD.toInt()
}

internal data class OfferPalette(
    val backgroundColor: Int,
    val surfaceColor: Int,
    val borderColor: Int,
    val primaryTextColor: Int,
    val mutedTextColor: Int,
) {
    val dark get() = backgroundColor == OverlayColors.background
    val badgeBackgroundColor get() = if (dark) OverlayColors.white else OverlayColors.black
    val badgeTextColor get() = if (dark) OverlayColors.black else OverlayColors.white

    fun signal(status: EvaluatedSignal, colorBlind: Boolean): Int = with(OverlayColors) {
        when (status) {
            EvaluatedSignal.GOOD -> if (colorBlind) {
                if (dark) info else blue
            } else if (dark) positive else green
            EvaluatedSignal.MEDIUM -> warning
            EvaluatedSignal.BAD -> if (colorBlind) {
                if (dark) purple else violet
            } else if (dark) negative else danger
        }
    }

    companion object {
        private val light = with(OverlayColors) {
            OfferPalette(white, lightSurface, lightEdge, background, lightMuted)
        }
        private val greenTheme = with(OverlayColors) {
            OfferPalette(greenBackground, greenSurface, green, black, background)
        }
        private val night = with(OverlayColors) {
            OfferPalette(background, surface, edge, white, muted)
        }

        fun fromSetting(theme: Int) = when (theme) {
            0 -> light
            2 -> greenTheme
            else -> night
        }
    }
}

internal object OverlayTheme {
    private val fonts = mutableMapOf<String, Typeface>()

    @Synchronized
    private fun font(context: Context, weight: String) = fonts.getOrPut(weight) {
        runCatching {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Inter-$weight.ttf")
        }.getOrElse {
            if (weight == "Medium") Typeface.DEFAULT else Typeface.DEFAULT_BOLD
        }
    }

    fun medium(context: Context) = font(context, "Medium")
    fun bold(context: Context) = font(context, "Bold")

    fun shape(context: Context, color: Int, radius: Int, border: Int? = null) =
        GradientDrawable().apply {
            val density = context.resources.displayMetrics.density
            cornerRadius = radius * density
            setColor(color)
            if (border != null) setStroke((density + 0.5f).toInt(), border)
        }
}
