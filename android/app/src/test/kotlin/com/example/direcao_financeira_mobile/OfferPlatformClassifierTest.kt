package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import org.junit.Assert.*
import org.junit.Test

class OfferPlatformClassifierTest {
    private fun linesOf(vararg text: String) = text.mapIndexed { i, t ->
        OcrLine(t, 40, i * 32, 460, i * 32 + 26)
    }

    @Test
    fun `classifica Uber mesmo com icone flutuante da 99`() {
        val lines = linesOf(
            "99",
            "UberX",
            "R$ 20,20",
            "4,89 (192)",
            "7 min (2.2 km)",
            "Rua Caetana Gatti, Colônia do Marçal",
            "11 minutos (4.4 km)",
            "Av. Presidente Castelo Branco",
            "Aceitar",
        )
        assertEquals("Uber", OfferPlatformClassifier.classify(lines.joinToString("\n") { it.text }, lines))
    }

    @Test
    fun `nao reclassifica janela Uber para 99 apenas com bolha 99 solta sem marcador forte`() {
        val lines = linesOf(
            "99",
            "R$ 20,20",
            "4,89 (192)",
            "7 min (2.2 km)",
            "Rua Caetana Gatti, Colônia do Marçal",
            "11 minutos (4.4 km)",
            "Av. Presidente Castelo Branco",
            "Aceitar",
        )
        val joined = lines.joinToString("\n") { it.text }
        assertNull(OfferPlatformClassifier.classify(joined, lines, platformHint = "Uber"))

        val strong99 = linesOf(
            "R$ 15,80",
            "Perfil Premium",
            "3min (200m)",
            "Rua A",
            "12min (5km)",
            "Rua B",
            "Aceitar por R$ 15,80",
        )
        assertEquals(
            "99",
            OfferPlatformClassifier.classify(
                strong99.joinToString("\n") { it.text },
                strong99,
                platformHint = "Uber",
            ),
        )
    }

    @Test
    fun `classifica 99, MoveSj e MeLevaSJ corretamente`() {
        val l99 = linesOf("R$ 15,80", "Perfil Premium", "3min (200m)", "Rua A", "12min (5km)", "Rua B", "Aceitar por R$ 15,80")
        assertEquals("99", OfferPlatformClassifier.classify(l99.joinToString("\n") { it.text }, l99))

        val lMove = linesOf("MoveSJ", "R$ 12,50", "8,0 km (R$ 1,56/km)", "25 min (R$ 0,50/min)", "Deslize para aceitar", "Endereco de origem")
        assertEquals("MoveSj", OfferPlatformClassifier.classify(lMove.joinToString("\n") { it.text }, lMove))

        val lMeLeva = linesOf("R$ 28,00", "Embarque - (660m) 1 min", "Av. Origem, 10", "Destino - 8 min", "Rua Destino, 300", "Aceitar")
        assertEquals("MeLevaSJ", OfferPlatformClassifier.classify(lMeLeva.joinToString("\n") { it.text }, lMeLeva))
    }

    @Test
    fun `nao atribui plataforma quando sinais sao ambiguos ou ausentes`() {
        val mixed = linesOf("UberX", "Perfil Premium", "R$ 20,00", "7 min (2.2 km)", "11 min (4.4 km)")
        assertNull(OfferPlatformClassifier.classify(mixed.joinToString("\n") { it.text }, mixed))

        val unknown = linesOf("Tela inicial", "Configurações", "12:30")
        assertNull(OfferPlatformClassifier.classify(unknown.joinToString("\n") { it.text }, unknown))
    }

    @Test
    fun `identidade da oferta separa embarque e viagem e preserva campos`() {
        val record = OfferIdentity.fromOfferData(
            captureId = 7L,
            platform = "Uber",
            source = OfferCaptureSource.LIVE,
            detectedAtEpochMs = 1700000000000L,
            offerData = mapOf(
                "platform_name" to "Uber",
                "valor_bruto" to "R$ 20,20",
                "km_total" to 6.6,
                "minutos_total" to 18,
                "origin_address" to "Rua Caetana Gatti",
                "destination_address" to "Tiradentes",
                "avaliacao" to "4,89",
                "tipo_corrida" to "UberX",
            ),
            legs = mapOf(
                "pickup_km" to 2.2,
                "pickup_minutes" to 7,
                "trip_km" to 4.4,
                "trip_minutes" to 11,
            ),
        )

        assertEquals("Uber", record.platform)
        assertEquals(2020, record.grossValueCents)
        assertEquals(2.2, record.pickupKm!!, 0.001)
        assertEquals(7, record.pickupMinutes)
        assertEquals(4.4, record.tripKm!!, 0.001)
        assertEquals(11, record.tripMinutes)
        assertEquals(6.6, record.totalKm, 0.001)
        assertEquals(18, record.totalMinutes)
        assertEquals(4.89, record.passengerRating!!, 0.001)
        assertEquals("PENDENTE", record.status)
    }
}
