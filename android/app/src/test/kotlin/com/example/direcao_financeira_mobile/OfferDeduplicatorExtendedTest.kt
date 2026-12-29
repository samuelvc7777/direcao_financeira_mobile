package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class OfferDeduplicatorExtendedTest {
    @Test
    fun `dedupe independente por plataforma nunca mistura Uber 99 MoveSj MeLevaSJ`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val base = mapOf(
            "valor_bruto" to "R$ 18,50",
            "km_total" to 6.0,
            "minutos_total" to 15,
            "origin_address" to "Rua das Flores, 10 - Centro",
            "destination_address" to "Av. Brasil, 200 - Fabricas",
        )
        for (platform in listOf("Uber", "99", "MoveSj", "MeLevaSJ")) {
            val offer = base + ("platform_name" to platform)
            assertNull("primeira de $platform", guard.recentDuplicateReason(offer, 1_000L))
            guard.rememberAcceptedOffer(offer, 1_000L)
        }
        for (platform in listOf("Uber", "99", "MoveSj", "MeLevaSJ")) {
            assertNotNull("releitura de $platform", guard.recentDuplicateReason(base + ("platform_name" to platform), 2_000L))
        }
    }

    @Test
    fun `dedupe da 99 trata ll como 11 virgula ponto e variacao de bairro sem esconder outra corrida`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val original = mapOf(
            "platform_name" to "99",
            "valor_bruto" to "R$ 15,80",
            "km_total" to 6.5,
            "minutos_total" to 11,
            "origin_address" to "Rua da Prata, 100 - Centro",
            "destination_address" to "Av. Leite de Castro, 50 - Fabricas",
        )
        val reread = mapOf(
            "platform_name" to "99",
            "valor_bruto" to "R$ 15.80",
            "km_total" to 6.5,
            "minutos_total" to 11,
            "origin_address" to "Rua da Prata, 100 - Centros",
            "destination_address" to "Av. Leite de Castro, 50 - Fabricas",
        )
        guard.rememberAcceptedOffer(original, 1_000L)
        assertNotNull(guard.recentDuplicateReason(reread, 2_000L))

        val samePriceDifferentOffer = original + ("origin_address" to "Rua das Acacias, 200 - Tijuco")
        assertNull(guard.recentDuplicateReason(samePriceDifferentOffer, 2_000L))
    }

    @Test
    fun `isolamento entre fonte real e Google Fotos impede contaminacao de dedupe`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val uber = mapOf(
            "platform_name" to "Uber",
            "valor_bruto" to "R$ 20,20",
            "km_total" to 6.6,
            "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, 10 - Colonia",
            "destination_address" to "Av. Tiradentes, 50 - Centro",
        )
        guard.rememberAcceptedOffer(uber, 1_000L, source = OfferCaptureSource.GOOGLE_PHOTOS)
        assertNull(guard.recentDuplicateReason(uber, 2_000L, source = OfferCaptureSource.LIVE))
        assertNotNull(guard.recentDuplicateReason(uber, 2_000L, source = OfferCaptureSource.GOOGLE_PHOTOS))
    }

    @Test
    fun `dez eventos consecutivos da mesma oferta geram apenas uma aceitacao`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val offer = mapOf(
            "platform_name" to "Uber",
            "valor_bruto" to "R$ 20,20",
            "km_total" to 6.6,
            "minutos_total" to 18,
            "origin_address" to "Rua Caetana Gatti, 10 - Colonia",
            "destination_address" to "Av. Presidente Castelo Branco, Tiradentes",
        )
        var accepted = 0
        repeat(10) { i ->
            val t = 1_000L + i * 350L
            if (guard.recentDuplicateReason(offer, t) == null) {
                accepted++
                guard.rememberAcceptedOffer(offer, t)
            }
        }
        assertEquals(1, accepted)
    }

    @Test
    fun `external_offer_id distinto preserva duas ofertas com mesmo valor e rota`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val base = mapOf(
            "platform_name" to "99",
            "valor_bruto" to "R$ 15,80",
            "km_total" to 6.5,
            "minutos_total" to 20,
            "origin_address" to "Rua A, 10 - Centro",
            "destination_address" to "Rua B, 20 - Centro",
        )
        guard.rememberAcceptedOffer(base + ("external_offer_id" to "id-1"), 1_000L)
        assertNull(guard.recentDuplicateReason(base + ("external_offer_id" to "id-2"), 2_000L))
        assertNotNull(guard.recentDuplicateReason(base + ("external_offer_id" to "id-1"), 2_000L))
    }

    @Test
    fun `MeLevaSJ deduplica mesma oferta e preserva outra com valor igual`() {
        val guard = RideOfferDuplicateGuard(20_000L)
        val offer = mapOf(
            "platform_name" to "MeLevaSJ",
            "valor_bruto" to "R$ 28,00",
            "km_total" to 4.5,
            "minutos_total" to 9,
            "origin_address" to "Av. Origem, 10 - Centro",
            "destination_address" to "Rua Destino Final, 300 - Bairro Final",
        )
        guard.rememberAcceptedOffer(offer, 1_000L)
        assertNotNull(guard.recentDuplicateReason(offer + ("valor_bruto" to "R$ 28.00"), 2_000L))
        assertNull(guard.recentDuplicateReason(offer + ("destination_address" to "Rua Outra, 999 - Matosinhos"), 2_000L))
    }
}
