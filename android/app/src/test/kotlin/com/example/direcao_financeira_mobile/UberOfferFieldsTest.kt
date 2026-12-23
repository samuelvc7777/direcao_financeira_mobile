package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.UberOcrParser
import com.example.direcao_financeira_mobile.parsers.UberOcrParser.OcrLine
import org.junit.Assert.*
import org.junit.Test

class UberOfferFieldsTest {
    private fun line(text: String, y: Int, x: Int = 120) = OcrLine(text, x, y, x + 210, y + 28)

    private val card = listOf(
        line("2 UberX", 770),
        OcrLine("R$ 20,20", 60, 837, 380, 900),
        line("4,89 (192)", 936),
        line("7 min (2.2 km)", 1047),
        line("Rua Caetana Gatti, Colônia do Marçal,", 1096),
        line("São João del Rei", 1138),
        line("11 minutos (4.4 km)", 1187),
        line("Avenida Presidente Castelo Branco,", 1237),
        line("Tiradentes (Rural), Tiradentes", 1278),
        line("Aceitar", 1380, 310),
    )

    private fun read(lines: List<OcrLine>): Map<String, Any> {
        val sorted = lines.sortedBy { it.top }
        val parsed = UberOcrParser().parsePositionedOffer(sorted.joinToString("\n") { it.text }, sorted)!!
        return UberOfferFields.clean(parsed, sorted)
    }

    @Test fun ignoresOtherWindowsAndStatusText() {
        val offer = read(card + listOf(
            line("ACÁCIAS", 1076, 950),
            line("Sítio Mãe do Coração", 1125, 760),
            line("Você está offline", 1220),
            line("Você está online", 1314),
            line("Ficar online", 1350),
        ))
        assertEquals("Rua Caetana Gatti, Colônia do Marçal, São João del Rei", offer["origin_address"])
        assertEquals("Avenida Presidente Castelo Branco, Tiradentes (Rural), Tiradentes", offer["destination_address"])
        assertEquals("R$ 20,20", offer["valor_bruto"])
        assertEquals(18, offer["minutos_total"])
        assertEquals(6.6, offer["km_total"] as Double, 0.001)
    }

    @Test fun ignoresCategoryAndIcon() {
        assertNull(read(card)["tipo_corrida"])
    }

    @Test fun missingOriginDoesNotMoveDestination() {
        val offer = read(card.filterNot { it.top in 1096..1138 })
        assertEquals("", offer["origin_address"])
        assertTrue(offer["destination_address"].toString().startsWith("Avenida Presidente"))
    }

    @Test fun stripsStatusOnSameLine() {
        val offer = read(card.map {
            if (it.top == 1237) it.copy(text = "Você está offline " + it.text) else it
        })
        assertTrue(offer["destination_address"].toString().startsWith("Avenida Presidente"))
    }
}
