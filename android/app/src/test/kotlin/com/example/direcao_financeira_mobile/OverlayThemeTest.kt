package com.example.direcao_financeira_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class OverlayThemeTest {
    @Test
    fun `keeps all three offer themes and defaults to dark`() {
        assertEquals(OverlayColors.white, OfferPalette.fromSetting(0).backgroundColor)
        assertEquals(OverlayColors.background, OfferPalette.fromSetting(1).backgroundColor)
        assertEquals(OverlayColors.greenBackground, OfferPalette.fromSetting(2).backgroundColor)
        assertEquals(OfferPalette.fromSetting(1), OfferPalette.fromSetting(-1))
    }

    @Test
    fun `color blind mode changes good and bad signals without changing the warning`() {
        for (theme in 0..2) {
            val palette = OfferPalette.fromSetting(theme)
            for (colorBlind in listOf(false, true)) {
                val colors = EvaluatedSignal.values().map { palette.signal(it, colorBlind) }
                assertEquals(3, colors.distinct().size)
                assertEquals(OverlayColors.warning, palette.signal(EvaluatedSignal.MEDIUM, colorBlind))
            }
            for (signal in listOf(EvaluatedSignal.GOOD, EvaluatedSignal.BAD)) {
                assertNotEquals(palette.signal(signal, false), palette.signal(signal, true))
            }
            assertNotEquals(palette.badgeBackgroundColor, palette.badgeTextColor)
        }
    }
}
