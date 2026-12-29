package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import org.junit.Assert.*
import org.junit.Test

class PickupNavigationExtendedTest {
    private fun line(text: String, y: Int, x: Int = 175, width: Int = 350) =
        PickupNavigation.Line(text, x, y, x + width, y + 30)

    @Test
    fun `detecta embarque da MoveSj sem aceitar tela de oferta`() {
        val nav = listOf(
            line("3 min", 1360, 120, 100),
            line("1,2 km", 1360, 260, 120),
            line("Cheguei no local de embarque", 1420, 120, 420),
        )
        val signal = PickupNavigation.detect("MoveSj", nav, 1600)
        assertNotNull(signal)
        assertEquals("MoveSj", signal?.get("platform"))
        assertEquals(3, signal?.get("minutes"))
        assertEquals(1.2, signal?.get("km") as Double, 0.001)

        assertNull(PickupNavigation.detect("MoveSj", nav + line("Deslize para aceitar", 1500), 1600))
        assertNull(PickupNavigation.detect("Uber", nav, 1600))
    }

    @Test
    fun `detecta embarque da MeLevaSJ sem confundir com oferta`() {
        val nav = listOf(
            line("4 min", 1370, 120, 100),
            line("1,5 km", 1370, 260, 120),
            line("Iniciar corrida", 1420, 120, 320),
            line("Me Leva SJ", 1470, 120, 260),
        )
        val signal = PickupNavigation.detect("MeLevaSJ", nav, 1600)
        assertNotNull(signal)
        assertEquals("MeLevaSJ", signal?.get("platform"))
        assertEquals(4, signal?.get("minutes"))
        assertEquals(1.5, signal?.get("km") as Double, 0.001)

        assertNull(PickupNavigation.detect("MeLevaSJ", nav + line("Aceitar", 1520), 1600))
    }

    @Test
    fun `regressao Uber 1l minutos e 6 min 2,2 km`() {
        val reader = GooglePhotosOfferReader(
            com.example.direcao_financeira_mobile.parsers.UberOcrParser(),
            com.example.direcao_financeira_mobile.parsers.NinetyNineOcrParser(),
            com.example.direcao_financeira_mobile.parsers.MeLevaSjParser(),
        )
        val lines = listOf(
            "UberX", "R$ 20,20", "4,89 (192)",
            "7 min (2.2 km)", "Rua Caetana Gatti, Colônia do Marçal,", "São João del Rei",
            "1l minutos (4.4 km)", "Avenida Presidente Castelo Branco,", "Tiradentes", "Aceitar",
        ).mapIndexed { i, text -> OcrLine(text, 40, i * 32, 420, i * 32 + 26) }
        val offer = reader.read(lines).offer
        assertNotNull(offer)
        assertEquals(18, offer?.get("minutos_total"))
        assertEquals(6.6, offer!!["km_total"] as Double, 0.001)
    }
}
