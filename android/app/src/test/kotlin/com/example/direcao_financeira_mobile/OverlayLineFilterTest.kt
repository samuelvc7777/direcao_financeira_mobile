package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import org.junit.Assert.assertEquals
import org.junit.Test

class OverlayLineFilterTest {
    @Test
    fun `escala e ignora linhas dentro da bolha, semaforo e pilula ativa`() {
        val lines = listOf(
            OcrLine("bubble", 20, 420, 120, 480),
            OcrLine("R$ 22,09", 720, 620, 920, 670),
            OcrLine("Até o embarque", 720, 680, 980, 720),
            OcrLine("R$/Km 3,20", 300, 120, 520, 180),
            OcrLine("4 min · 1,4 km", 360, 1720, 700, 1770),
            OcrLine("Chegue antes de 22:34", 300, 1790, 760, 1840),
        )
        val overlays = listOf(
            ScreenBounds(0, 200, 80, 260),
            ScreenBounds(340, 300, 520, 380),
            ScreenBounds(120, 40, 300, 110),
        ).map {
            OverlayLineFilter.scale(it, screenWidth = 540, screenHeight = 960, imageWidth = 1080, imageHeight = 1920)
        }

        val kept = OverlayLineFilter.filter(lines, overlays).map { it.text }
        assertEquals(listOf("4 min · 1,4 km", "Chegue antes de 22:34"), kept)
    }

    @Test
    fun `ignora retangulos vazios ou dimensoes invalidas`() {
        val lines = listOf(OcrLine("Chegue antes de 22:34", 200, 1400, 500, 1440))
        val invalid = OverlayLineFilter.scale(
            ScreenBounds(0, 0, 100, 100),
            screenWidth = 0,
            screenHeight = 0,
            imageWidth = 1080,
            imageHeight = 1920,
        )
        assertEquals(listOf("Chegue antes de 22:34"), OverlayLineFilter.filter(lines, listOf(invalid)).map { it.text })
        assertEquals(listOf("Chegue antes de 22:34"), OverlayLineFilter.filter(lines, emptyList()).map { it.text })
    }
}
