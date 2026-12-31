package com.example.direcao_financeira_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RideOfferDuplicateGuardTest {
    private val guard = RideOfferDuplicateGuard(duplicateWindowMs = 20_000L)

    private val uber = mapOf(
        "platform_name" to "Uber", "valor_bruto" to "R$ 15,50",
        "km_total" to 8.2, "minutos_total" to 19,
        "origin_address" to "Rua das Flores, 10 - Centro",
        "destination_address" to "Av. Brasil, 42 - Centro",
    )

    @Test
    fun `Uber nao duplica quando OCR troca Centro por Centros na mesma oferta`() {
        val original = uber + mapOf(
            "valor_bruto" to "R$ 20,76", "minutos_total" to 16,
            "origin_address" to "Acácias Sítio Mãe do Coração",
            "destination_address" to "Você está offline Rua Comendador Bastos, Centro, São João del Rei",
        )
        val reread = original + ("destination_address" to
            "Você está offline Rua Comendador Bastos, Centros São João del Rei")
        guard.rememberAcceptedOffer(original, 1_000)
        assertNotNull(guard.recentDuplicateReason(reread, 2_000))
    }

    @Test
    fun `Uber nao duplica quando endereco sem numero perde a segunda linha`() {
        val original = uber + mapOf(
            "valor_bruto" to "R$ 20,20", "km_total" to 6.6, "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal, São João del Rei",
            "destination_address" to "Avenida Presidente Castelo Branco, Tiradentes (Rural), Tiradentes",
        )
        val truncated = original + mapOf(
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal",
            "destination_address" to "Avenida Presidente Castelo Branco",
        )
        guard.rememberAcceptedOffer(original, 1_000)
        assertNotNull(guard.recentDuplicateReason(truncated, 2_000))
    }

    @Test
    fun `Uber nao duplica com leve variacao de ETA e distancia mantendo preco e rota`() {
        val original = uber + mapOf(
            "valor_bruto" to "R$ 20,20", "km_total" to 6.6, "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal, São João del Rei",
            "destination_address" to "Avenida Presidente Castelo Branco, Tiradentes",
        )
        val moved = original + mapOf("km_total" to 6.4, "minutos_total" to 17)
        guard.rememberAcceptedOffer(original, 1_000)
        assertNotNull(guard.recentDuplicateReason(moved, 2_000))
    }

    @Test
    fun `Uber nao duplica com ruido de OCR simultaneo na origem e no destino`() {
        val original = uber + mapOf(
            "valor_bruto" to "R$ 20,20", "km_total" to 6.6, "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal, São João del Rei",
            "destination_address" to "Avenida Presidente Castelo Branco, Centro, São João del Rei",
        )
        val noisyBoth = original + mapOf(
            "origin_address" to "Rua Caetana Gatti, Colonias do Marçal, São João del Rei",
            "destination_address" to "Avenida Presidente Castelo Branco, Centros, São João del Rei",
        )
        guard.rememberAcceptedOffer(original, 1_000)
        assertNotNull(guard.recentDuplicateReason(noisyBoth, 2_000))
    }

    @Test
    fun `99 nao duplica com endereco truncado sem numero nem com abreviacao`() {
        val original = mapOf(
            "platform_name" to "99", "valor_bruto" to "R$ 15,80",
            "km_total" to 5.8, "minutos_total" to 15,
            "origin_address" to "Campos Distribuidora, Rua Sena Madureira - Pontilhão",
            "destination_address" to "Avenida Leite de Castro, Centro - São João del Rei",
        )
        val reread = original + mapOf(
            "origin_address" to "Campos Distribuidora, R. Sena Madureira",
            "destination_address" to "Av. Leite de Castro, Centros - São João del Rei",
        )
        guard.rememberAcceptedOffer(original, 1_000)
        assertNotNull(guard.recentDuplicateReason(reread, 2_000))
    }

    @Test
    fun `prefixo sem numero nao engole endereco numerado distinto`() {
        val withoutNumber = uber + mapOf(
            "origin_address" to "Rua das Flores, 10 - Centro",
            "destination_address" to "Av. Brasil",
        )
        val withNumber = withoutNumber + ("destination_address" to "Av. Brasil, 42")
        guard.rememberAcceptedOffer(withoutNumber, 1_000)
        assertNull(guard.recentDuplicateReason(withNumber, 2_000))
    }

    @Test
    fun `Uber preserva ruas e numeros distintos mesmo quando muda um caractere`() {
        val prefix = "Rua Comendador "
        val suffix = ", Centro, São João del Rei"
        val original = uber + ("destination_address" to "${prefix}Bastos 12$suffix")
        guard.rememberAcceptedOffer(original, 1_000)
        for (street in listOf("Bastos 13", "Bastos 123", "Barros 12", "Basto 12")) {
            val other = original + ("destination_address" to "$prefix$street$suffix")
            assertNull(guard.recentDuplicateReason(other, 2_000))
        }
    }

    @Test
    fun `nao esconde outra oferta com mesmo preco e medidas`() {
        guard.rememberAcceptedOffer(uber, 1_000)
        for (change in listOf(
            "destination_address" to "Av. Brasil, 420 - Centro",
            "origin_address" to "Rua das Flores, 11 - Centro",
            "destination_address" to "Rua das Palmeiras, 42 - Centro",
            "valor_bruto" to "R$ 15,51",
            "km_total" to 9.2,
        )) {
            assertNull(guard.recentDuplicateReason(uber + change, 2_000))
        }
    }

    @Test
    fun `nao prolonga bloqueio Uber sem novas leituras`() {
        guard.rememberAcceptedOffer(uber, 1_000)
        assertNull(guard.recentDuplicateReason(uber, 21_001))
    }

    @Test
    fun `bloqueia releitura Uber com destino truncado`() {
        guard.rememberAcceptedOffer(uber, 1_000)
        val reread = uber + ("destination_address" to "Av. Brasil, 42")
        assertNotNull(guard.recentDuplicateReason(reread, 2_000))
    }

    @Test
    fun `bloqueia Uber repetida depois de outra plataforma`() {
        guard.rememberAcceptedOffer(uber, 1_000)
        val other = uber + ("platform_name" to "99")
        assertNull(guard.recentDuplicateReason(other, 2_000))
        guard.rememberAcceptedOffer(other, 2_000)
        assertNotNull(guard.recentDuplicateReason(uber, 3_000))
    }

    @Test
    fun `mantem bloqueio enquanto o mesmo card continua visivel`() {
        guard.rememberAcceptedOffer(uber, 1_000)
        for (time in 2_000L..25_000L step 1_000L) {
            assertNotNull(guard.recentDuplicateReason(uber, time))
        }
        assertNull(guard.recentDuplicateReason(uber, 46_000))
    }

    @Test
    fun `bloqueia mesma corrida movesj mesmo com destino truncado pelo ocr`() {
        val original =
            moveSjOffer(
                passenger = "Samuel",
                price = "R$ 12,66",
                km = 1.5,
                minutes = 4,
                origin = "R. Joaquim Portugal, 15 - Matozinhos, Sao Joao del Rei - MG",
                destination = "Av. Leite de Castro, 617 - Fabricas, Sao Joao del Rei - MG",
            )
        val reread =
            moveSjOffer(
                passenger = "Samuel",
                price = "R$ 12,66",
                km = 1.6,
                minutes = 5,
                origin = "R. Joaquim Portugal, 15 - Matozinhos, Sao Joao",
                destination = "Av. Leite de Castro, 617 - Fabricas, Sao Joao",
            )

        guard.rememberAcceptedOffer(original, acceptedAtElapsed = 1_000L)

        assertNotNull(guard.recentDuplicateReason(reread, nowElapsed = 1_800L))
    }

    @Test
    fun `nao bloqueia corrida diferente da movesj com mesmo valor`() {
        val original =
            moveSjOffer(
                passenger = "Samuel",
                price = "R$ 12,66",
                km = 1.5,
                minutes = 4,
                origin = "R. Joaquim Portugal, 15 - Matozinhos, Sao Joao del Rei - MG",
                destination = "Av. Leite de Castro, 617 - Fabricas, Sao Joao del Rei - MG",
            )
        val differentRide =
            moveSjOffer(
                passenger = "Larissa",
                price = "R$ 12,66",
                km = 3.4,
                minutes = 9,
                origin = "Av. Presidente Tancredo Neves, 120 - Centro",
                destination = "Rua Antonio Rocha, 88 - Senhor dos Montes",
            )

        guard.rememberAcceptedOffer(original, acceptedAtElapsed = 1_000L)

        assertNull(guard.recentDuplicateReason(differentRide, nowElapsed = 2_000L))
    }

    @Test
    fun `rejeita dados movesj sem rota confiavel`() {
        val invalid =
            moveSjOffer(
                passenger = "Samuel",
                price = "R$ 12,66",
                km = 1.5,
                minutes = 4,
                origin = "R. Joaquim Portugal",
                destination = "R. Joaquim Portugal",
            )

        assertFalse(guard.hasReliableMoveSjOfferData(invalid))
        assertTrue(
            guard.hasReliableMoveSjOfferData(
                invalid + mapOf("destination_address" to "Av. Leite de Castro, 617 - Fabricas"),
            ),
        )
    }

    @Test
    fun `aceita destino movesj com nome de lugar curto`() {
        val offer =
            moveSjOffer(
                passenger = "Juliana",
                price = "R$ 14,61",
                km = 5.3,
                minutes = 13,
                origin = "Rua Delegado Jose Lima, 201 - Guarda-Mor - Sao Joao del Rei - MG",
                destination = "Independente",
            )

        assertTrue(guard.hasReliableMoveSjOfferData(offer))
    }

    @Test
    fun `99 leitura parcial com 1 trecho ou rota estimada enriquece mesma sessao ao ler 2 trechos`() {
        val partial = mapOf(
            "local_offer_id" to "live-99-1",
            "platform_name" to "99",
            "valor_bruto" to "R$ 15,80",
            "km_total" to 0.2,
            "minutos_total" to 3,
            "stats_incomplete" to true,
            "origin_address" to "Rua da Prata, 100 - Centro",
            "destination_address" to "",
        )
        guard.rememberAcceptedOffer(partial, 1_000L)

        val complete = mapOf(
            "platform_name" to "99",
            "valor_bruto" to "R$ 15,80",
            "km_total" to 5.8,
            "minutos_total" to 18,
            "origin_address" to "Rua da Prata, 100 - Centro",
            "destination_address" to "Av. Leite de Castro, 50 - Fabricas",
        )
        val res = guard.resolveOffer(complete, 2_000L, originatingPlatformHint = "99")
        assertTrue(res is OfferResolution.Enrich)
        val enrich = res as OfferResolution.Enrich
        assertEquals("live-99-1", enrich.existingOfferId)
        assertEquals(5.8, enrich.mergedOfferData["km_total"] as Double, 0.001)
        assertEquals("Av. Leite de Castro, 50 - Fabricas", enrich.mergedOfferData["destination_address"])
    }

    @Test
    fun `reclassificacao Uber para 99 bloqueia duplicata da sessao ativa mas preserva simultaneas reais`() {
        val uberOffer = uber + mapOf(
            "local_offer_id" to "live-uber-77",
            "valor_bruto" to "R$ 20,20",
            "km_total" to 6.6,
            "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal",
            "destination_address" to "Avenida Presidente Castelo Branco, Tiradentes",
        )
        guard.rememberAcceptedOffer(uberOffer, 1_000L)

        val reclassified = uberOffer + mapOf("platform_name" to "99")
        val blocked = guard.resolveOffer(
            reclassified,
            2_000L,
            originatingPlatformHint = "Uber",
        )
        assertTrue(blocked is OfferResolution.Duplicate)

        val genuineSimultaneous = guard.resolveOffer(
            reclassified,
            2_000L,
            originatingPlatformHint = "99",
        )
        assertTrue(genuineSimultaneous is OfferResolution.New)
    }

    @Test
    fun `histerese fecha sessao apos sumico do card permitindo nova corrida com mesmo preco`() {
        val first = uber + ("local_offer_id" to "live-uber-1")
        guard.rememberAcceptedOffer(first, 1_000L)

        // Two misses are still inside grace window -> keeps blocking.
        guard.onNoOfferFrame("Uber", 2_000L)
        guard.onNoOfferFrame("Uber", 3_000L)
        assertTrue(guard.resolveOffer(uber, 3_200L) is OfferResolution.Duplicate)

        // Three misses AND >= 2.5s elapsed -> session closes, next ride is read as NEW.
        guard.onNoOfferFrame("Uber", 4_000L)
        guard.onNoOfferFrame("Uber", 5_000L)
        guard.onNoOfferFrame("Uber", 6_000L)
        assertTrue(guard.resolveOffer(uber, 6_200L) is OfferResolution.New)
    }

    @Test
    fun `expiracao explicita libera imediatamente a proxima corrida`() {
        val first = uber + ("local_offer_id" to "live-uber-2")
        guard.rememberAcceptedOffer(first, 1_000L)
        guard.expireActiveSession("Uber")
        assertTrue(guard.resolveOffer(uber, 1_500L) is OfferResolution.New)
    }

    @Test
    fun `enriquecimento Uber completa endereco vazio sem criar segunda corrida`() {
        val partial = uber + mapOf(
            "local_offer_id" to "live-uber-partial",
            "origin_address" to "",
            "destination_address" to "Av. Brasil, 42 - Centro",
        )
        guard.rememberAcceptedOffer(partial, 1_000L)

        val complete = uber + mapOf(
            "origin_address" to "Rua das Flores, 10 - Centro",
            "destination_address" to "Av. Brasil, 42 - Centro",
        )
        val res = guard.resolveOffer(complete, 2_000L)
        assertTrue(res is OfferResolution.Enrich)
        val enrich = res as OfferResolution.Enrich
        assertEquals("live-uber-partial", enrich.existingOfferId)
        assertEquals("Rua das Flores, 10 - Centro", enrich.mergedOfferData["origin_address"])
    }

    private fun moveSjOffer(
        passenger: String,
        price: String,
        km: Double,
        minutes: Int,
        origin: String,
        destination: String,
    ): Map<String, Any> {
        return mapOf(
            "app" to "MoveSj",
            "platform_name" to "MoveSj",
            "valor_bruto" to price,
            "km_total" to km,
            "minutos_total" to minutes,
            "passenger_name" to passenger,
            "origin_address" to origin,
            "destination_address" to destination,
        )
    }
}
