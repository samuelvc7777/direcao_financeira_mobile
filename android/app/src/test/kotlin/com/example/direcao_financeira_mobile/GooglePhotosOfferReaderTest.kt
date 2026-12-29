package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MeLevaSjParser
import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import com.example.direcao_financeira_mobile.parsers.NinetyNineOcrParser
import com.example.direcao_financeira_mobile.parsers.UberOcrParser
import org.junit.Assert.*
import org.junit.Test

class GooglePhotosOfferReaderTest {
    private val reader = GooglePhotosOfferReader(UberOcrParser(), NinetyNineOcrParser(), MeLevaSjParser())
    private val uber = listOf(
        "2 UberX", "R$ 20,20", "4,89 (192)", "Verificado",
        "7 min (2.2 km)", "Rua Caetana Gatti, Colônia do Marçal,", "São João del Rei",
        "11 minutos (4.4 km)", "Avenida Presidente Castelo Branco,", "Tiradentes (Rural), Tiradentes", "Aceitar",
    )
    private val ride99 = listOf(
        "R$13,90", "Perfil Premium", "3min (138m)", "Rua das Flores, 12",
        "15min (5,6km)", "Rua do Campo, 10", "Aceitar",
    )

    private fun read(text: List<String>) = reader.read(text.mapIndexed { i, line ->
        OcrLine(line, 50, i * 30, 420, i * 30 + 25)
    }).offer

    @Test fun uberRetainsCleanFieldsAndBothLegs() {
        val offer = read(uber)!!
        assertEquals("Uber", offer["platform_name"])
        assertNull(offer["tipo_corrida"])
        assertEquals("Rua Caetana Gatti, Colônia do Marçal, São João del Rei", offer["origin_address"])
        assertEquals(18, offer["minutos_total"])
        assertEquals(6.6, offer["km_total"] as Double, 0.001)
        assertTrue(OfferLegs.extract(offer, uber).isNotEmpty())
    }

    @Test fun readsScaledUberCardWithBadgeJoinedToIconAndPhotosControls() {
        val offer = read(listOf("Hoje", "2UberX") + uber.drop(1) + listOf("Editar", "Excluir"))!!
        assertEquals("R$ 20,20", offer["valor_bruto"])
        assertEquals(18, offer["minutos_total"])
        assertEquals(6.6, offer["km_total"] as Double, 0.001)
    }

    @Test fun readsOriginalPhotoTranscriptAndNoisyRouteVariants() {
        val transcript = listOf(
            "50", "São João Del Rei", "uberX", "R$ 20,20", "e Verificado", "* 4,89 (192)",
            "7 min (2.2 km)", "Rua Caetana Gatti, Colônia do Marçal,", "São João del Rei",
            "11 minutos (4.4 km)", "Avenida Presidente Castelo Branco,",
            "Tiradentes (Rural), Tiradentes", "Aceitar", "o",
        )
        for (second in listOf("11 minutos (4.4 km)", "11 minutos 4.4 km)", "ll minutos (4,4 km)",
            "11 min. [4. 4 k m]", "11 m1nut0s (4.4 km")) {
            val offer = read(transcript.map { if (it.startsWith("11 ")) second else it })
            assertEquals(second, "R$ 20,20", offer?.get("valor_bruto"))
            assertEquals(18, offer?.get("minutos_total"))
            assertEquals(6.6, offer!!["km_total"] as Double, 0.001)
        }
    }

    @Test fun neverGuessesAMissingLegOrDropsAnExtraLeg() {
        assertNull(read(uber.filterNot { it.startsWith("11 ") }))
        assertNull(read(uber + "5 min 1.2 km"))
    }

    @Test fun liveUberCorrectsMlKitBeforeParsingAndCachingBothLegs() {
        val raw = uber.mapIndexed { i, text ->
            OcrLine(text.replace("11 minutos", "o ll minutos"), 50, i * 30, 420, i * 30 + 25)
        }
        val lines = OfferOcrLines.uber(raw)
        val labels = lines.map { it.text }
        val offer = UberOcrParser().parsePositionedOffer(labels.joinToString("\n"), lines)!!
        assertEquals(18, offer["minutos_total"])
        assertEquals(6.6, offer["km_total"] as Double, 0.001)
        assertTrue(OfferLegs.extract(offer, labels).isNotEmpty())
    }

    @Test fun readsUberPickupInMeters() {
        val offer = read(uber.map { it.replace("2.2 km", "350 m") })!!
        assertEquals(4.75, offer["km_total"] as Double, 0.001)
    }

    @Test fun readsUberLegSplitAcrossOcrLines() {
        val offer = read(uber.take(4) + listOf("7 min", "(2.2 km)") + uber.drop(5))!!
        assertEquals(6.6, offer["km_total"] as Double, 0.001)
    }

    @Test fun recognizes99WithPickupInMeters() {
        val offer = read(ride99)!!
        assertEquals("99", offer["platform_name"])
        assertEquals(5.738, offer["km_total"] as Double, 0.001)
        assertEquals(18, offer["minutos_total"])
    }

    @Test fun acceptsFragmentedCurrencyOnPhoto() {
        val offer = read(uber.map { it.replace("R$", "R $") })
        assertEquals("R$ 20,20", offer?.get("valor_bruto"))
    }

    @Test fun keepsUberHeaderWhenPriceBoundsAreShort() {
        val lines = uber.mapIndexed { i, text ->
            OcrLine(text, 50, i * 42, 420, i * 42 + if (i == 1) 19 else 26)
        }
        assertEquals("Uber", reader.read(lines).offer?.get("platform_name"))
    }

    @Test fun acceptsSpacesInsideRouteParentheses() {
        val offer = read(uber.map { it.replace("(2.2 km)", "( 2.2 km )") })
        assertEquals(18, offer?.get("minutos_total"))
    }

    @Test fun rejectsMixedIncompleteAndUnidentifiedScreens() {
        assertNull(read(uber + ride99))
        assertNull(read(listOf("Perfil Premium") + uber))
        assertNull(read(uber.drop(1)))
        assertNull(read(ride99.take(4)))
        assertNull(read(listOf("Google Fotos", "Hoje", "Galeria")))
    }

    @Test fun floating99IconIsNotASecondCard() {
        assertEquals("Uber", read(listOf("99") + uber)?.get("platform_name"))
    }

    @Test fun keepsMeLevaSupport() {
        val offer = read(listOf("R$ 28,00", "Embarque - (660m) 1 min", "Av. Origem, 10 - Centro",
            "Destino - 8 min", "Rua Destino Final, 300 - Bairro Final", "Moto Taxi", "Dinheiro"))
        assertEquals("MeLevaSJ", offer?.get("platform_name"))
    }

    @Test fun photoRereadUsesTheLiveUberFilter() {
        val guard = RideOfferDuplicateGuard(20_000)
        guard.rememberAcceptedOffer(read(uber)!!, 1_000)
        assertNotNull(guard.recentDuplicateReason(read(uber)!!, 2_000))
        assertNull(guard.recentDuplicateReason(read(ride99)!!, 3_000))
    }
}
