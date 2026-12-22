package com.example.direcao_financeira_mobile.parsers

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UberOcrParserTest {
    private val parser = UberOcrParser()

    private fun line(text: String, y: Int, x: Int = 120, width: Int = 450, height: Int = 30) =
        UberOcrParser.OcrLine(text, x, y, x + width, y + height)

    private val card = listOf(
        line("UberX", 772), line("R$ 20,20", 839, 60, 325, 61),
        line("4,89 (192)", 944, 120, 137), line("Verificado", 945, 345, 145),
        line("7 min (2.2 km)", 1048),
        line("Rua Caetana Gatti, Colônia do Marçal,", 1097),
        line("São João del Rei", 1139),
        line("11 minutos (4.4 km)", 1189),
        line("Avenida Presidente Castelo Branco,", 1237),
        line("Tiradentes (Rural), Tiradentes", 1280),
        line("Aceitar", 1384),
    )

    private fun read(lines: List<UberOcrParser.OcrLine>) =
        parser.parsePositionedOffer(lines.joinToString("\n") { it.text }, lines)

    @Test fun shortPriceBoxKeepsUberHeader() {
        assertEquals(read(card), read(card.map { if (it.top == 839) it.copy(bottom = 867) else it }))
    }

    @Test fun routeFragmentsOnAdjacentRowsKeepBothAddresses() {
        val split = card.filterNot { it.top == 1048 } + listOf(
            line("7 min", 1046, 120, 80, 20), line("(2.2 km)", 1068, 208, 112, 20),
        )
        assertEquals(read(card), read(split))
    }

    @Test fun acceptsCommonOcrVariationsInsideUberCard() {
        val expected = read(card)
        for (price in listOf("RS 20,20", "R $ 20, 20", "R$ 20,2 0")) {
            assertEquals(price, expected, read(card.map { if (it.top == 839) it.copy(text = price) else it }))
        }
    }

    @Test fun lostParenthesesAndMeters() {
        val data = read(card.map { if (it.top == 1048) it.copy(text = "7 min 850 m") else it })
        assertEquals(0.85, data?.get("pickup_km"))
        assertEquals(5.25, data?.get("km_total"))
    }

    @Test fun rejectsUnrelatedMapAndIncompleteRoute() {
        assertEquals(null, read(card.drop(1)))
        assertEquals(null, read(card.filterNot { it.top == 1048 }))
    }

    @Test fun realUberXCard() {
        val data = requireNotNull(read(card))
        assertEquals("R$ 20,20", data["valor_bruto"])
        assertEquals("4,89", data["avaliacao"])
        assertEquals(192, data["corridas_total"])
        assertEquals(7, data["pickup_minutes"])
        assertEquals(2.2, data["pickup_km"] as Double, 0.001)
        assertEquals(18, data["minutos_total"])
        assertEquals(6.6, data["km_total"] as Double, 0.001)
        assertEquals("Rua Caetana Gatti, Colônia do Marçal, São João del Rei", data["origin_address"])
        assertEquals("Avenida Presidente Castelo Branco, Tiradentes (Rural), Tiradentes", data["destination_address"])
    }

    @Test fun dotPriceIsSafeForBrazilianCurrencyReaders() {
        assertEquals("R$ 20,20", read(card.map { if (it.top == 839) it.copy(text = "R$ 20.20") else it })?.get("valor_bruto"))
    }

    @Test fun splitPriceAndRating() {
        val split = card.filterNot { it.top == 839 || it.top == 944 } + listOf(
            line("R$", 840, 60, 94, 60), line("20,20", 837, 174, 210, 64),
            line("4,89", 944, 120, 60), line("(192)", 943, 188, 70),
        )
        assertEquals(read(card), read(split))
    }

    @Test fun splitRouteAndDecimalSpaces() {
        val split = card.filterNot { it.top == 1048 } + listOf(
            line("7 min", 1048, 120, 79), line("(2, 2 km)", 1046, 205, 115),
        )
        assertEquals(read(card), read(split))
    }

    @Test fun missingPickupNeverPromotesDestination() {
        val data = requireNotNull(read(card.filterNot { it.top in 1097..1139 }))
        assertEquals("", data["origin_address"])
        assertEquals(read(card)?.get("destination_address"), data["destination_address"])
    }

    @Test fun duplicatedOcrLineDoesNotInflateTotals() {
        assertEquals(read(card), read(card + line("7 min (2.2 km)", 1049)))
    }

    @Test fun mainPriceWinsOverSmallerTextAboveCard() {
        assertEquals(read(card), read(card + line("R$ 2,15/km", 730, 70, 125, 22)))
    }

    @Test fun unknownRatingDoesNotBecomeFiveStars() {
        assertEquals("", read(card.filterNot { it.top == 944 })?.get("avaliacao"))
    }

    @Test fun twoIdenticalLegsAtDifferentPositionsAreBothCounted() {
        val data = read(card.map { if (it.top == 1189) it.copy(text = "7 min (2.2 km)") else it })
        assertEquals(14, data?.get("minutos_total"))
        assertEquals(4.4, data?.get("km_total") as Double, 0.001)
    }

    @Test fun incompletePriceIsNotRoundedOrInflated() {
        for (value in listOf("R$ 20,", "R$ 20,2", "R$ 2020", "R$ 20,200")) {
            assertEquals(null, read(card.map { if (it.top == 839) it.copy(text = value) else it }))
        }
    }

    @Test
    fun `ocr posicional le oferta uberx pelo card`() {
        val lines =
            listOf(
                UberOcrParser.OcrLine("14:33", 42, 30, 125, 70),
                UberOcrParser.OcrLine("240 m", 170, 22, 295, 70),
                UberOcrParser.OcrLine("BR-265", 380, 240, 500, 290),
                UberOcrParser.OcrLine("UberX", 170, 1020, 310, 1078),
                UberOcrParser.OcrLine("R$ 12,30", 84, 1135, 560, 1240),
                UberOcrParser.OcrLine("4,93 (42)", 165, 1280, 360, 1335),
                UberOcrParser.OcrLine("10 min (4.0 km)", 165, 1420, 460, 1480),
                UberOcrParser.OcrLine("Rua Marco Aurelio Stefani,", 165, 1490, 620, 1545),
                UberOcrParser.OcrLine("Barbacena, Barbacena", 165, 1550, 590, 1605),
                UberOcrParser.OcrLine("11 minutos (4.4 km)", 165, 1608, 510, 1665),
                UberOcrParser.OcrLine("condominio adib kyrillos, 39,", 165, 1690, 680, 1745),
                UberOcrParser.OcrLine("Pontilhao, Barbacena", 165, 1750, 600, 1805),
                UberOcrParser.OcrLine("Aceitar", 390, 1860, 560, 1920),
            )

        val offerData = parser.parsePositionedOffer(lines.joinToString("\n") { it.text }, lines)

        assertNotNull(offerData)
        assertEquals("Uber", offerData!!["app"])
        assertEquals("Uber", offerData["platform_name"])
        assertEquals("R$ 12,30", offerData["valor_bruto"])
        assertEquals(8.4, offerData["km_total"] as Double, 0.01)
        assertEquals(21, offerData["minutos_total"])
        assertEquals(10, offerData["pickup_minutes"])
        assertEquals(4.0, offerData["pickup_km"] as Double, 0.01)
        assertEquals("4,93", offerData["avaliacao"])
        assertEquals(42, offerData["corridas_total"])
        assertEquals("UberX", offerData["tipo_corrida"])
        assertTrue(offerData["origin_address"].toString().contains("Marco Aurelio"))
        assertTrue(offerData["destination_address"].toString().contains("adib kyrillos"))
    }
}
