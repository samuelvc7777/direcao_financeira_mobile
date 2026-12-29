package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class OfferComparisonEvaluatorTest {
    private val defaultConfig = OfferEvaluationConfig(
        indicators = mapOf("R$/Km" to true, "R$/Hora" to true, "Lucro/H" to true, "Nota" to true),
        gainPerKmBad = 1.57,
        gainPerKmGood = 2.60,
        gainPerHourBad = 19.67,
        gainPerHourGood = 32.50,
        passengerRatingBad = 4.6,
        passengerRatingGood = 5.0,
        fuelPricePerLiterCents = 600,
        kmPerLiter = 10.0,
        displayDurationMs = 10_000L,
    )

    private fun offer(
        id: String,
        platform: String,
        value: String,
        km: Double,
        minutes: Int,
        rating: String? = "4,9",
    ) = mapOf<String, Any>(
        "local_offer_id" to id,
        "platform_name" to platform,
        "valor_bruto" to value,
        "km_total" to km,
        "minutos_total" to minutes,
        "avaliacao" to (rating ?: ""),
    )

    @Test
    fun `uma oferta mantem modo single e duas ou mais entram em modo multi com destaque da melhor`() {
        val evaluator = OfferComparisonEvaluator(defaultConfig)
        evaluator.addOrUpdate(offer("o1", "Uber", "R$ 20,20", 6.6, 18), nowElapsedMs = 1_000L)
        val single = evaluator.snapshot(1_000L)
        assertEquals(OfferOverlayMode.SINGLE, single.mode)
        assertEquals(1, single.visible.size)
        assertNull(single.bestOfferId)

        evaluator.addOrUpdate(offer("o2", "99", "R$ 15,80", 6.5, 20), nowElapsedMs = 1_500L)
        evaluator.addOrUpdate(offer("o3", "MoveSj", "R$ 12,50", 8.0, 25), nowElapsedMs = 2_000L)
        val multi = evaluator.snapshot(2_000L)
        assertEquals(OfferOverlayMode.MULTI, multi.mode)
        assertEquals(3, multi.visible.size)
        assertEquals(0, multi.extraCount)
        assertEquals("o1", multi.bestOfferId)
    }

    @Test
    fun `limita exibicao a 3 ofertas e informa quantidade adicional`() {
        val evaluator = OfferComparisonEvaluator(defaultConfig)
        evaluator.addOrUpdate(offer("o1", "Uber", "R$ 20,20", 6.6, 18), nowElapsedMs = 1_000L)
        evaluator.addOrUpdate(offer("o2", "99", "R$ 15,80", 6.5, 20), nowElapsedMs = 1_100L)
        evaluator.addOrUpdate(offer("o3", "MoveSj", "R$ 12,50", 8.0, 25), nowElapsedMs = 1_200L)
        evaluator.addOrUpdate(offer("o4", "MeLevaSJ", "R$ 18,00", 7.0, 19), nowElapsedMs = 1_300L)

        val snap = evaluator.snapshot(1_300L)
        assertEquals(3, snap.visible.size)
        assertEquals(1, snap.extraCount)
        assertEquals(4, snap.totalActive)
    }

    @Test
    fun `cada oferta tem expiracao independente sem renovar a anterior`() {
        val evaluator = OfferComparisonEvaluator(defaultConfig)
        evaluator.addOrUpdate(offer("o1", "Uber", "R$ 20,20", 6.6, 18), nowElapsedMs = 1_000L)
        evaluator.addOrUpdate(offer("o2", "99", "R$ 15,80", 6.5, 20), nowElapsedMs = 6_000L)

        val after11s = evaluator.snapshot(11_001L)
        assertEquals(OfferOverlayMode.SINGLE, after11s.mode)
        assertEquals(listOf("o2"), after11s.visible.map { it.localOfferId })

        val after16s = evaluator.snapshot(16_001L)
        assertEquals(OfferOverlayMode.HIDDEN, after16s.mode)
        assertTrue(after16s.visible.isEmpty())
    }

    @Test
    fun `nao destaca melhor oferta quando dados sao insuficientes para comparacao confiavel`() {
        val evaluator = OfferComparisonEvaluator(defaultConfig)
        evaluator.addOrUpdate(offer("o1", "Uber", "R$ 20,20", 6.6, 18), nowElapsedMs = 1_000L)
        evaluator.addOrUpdate(offer("o2", "99", "R$ 18,00", 0.0, 0), nowElapsedMs = 1_100L)

        val snap = evaluator.snapshot(1_100L)
        assertEquals(OfferOverlayMode.MULTI, snap.mode)
        assertNull(snap.bestOfferId)
    }

    @Test
    fun `remover uma oferta aceita preserva as demais ofertas visiveis`() {
        val evaluator = OfferComparisonEvaluator(defaultConfig)
        evaluator.addOrUpdate(offer("o1", "Uber", "R$ 20,20", 6.6, 18), nowElapsedMs = 1_000L)
        evaluator.addOrUpdate(offer("o2", "99", "R$ 15,80", 6.5, 20), nowElapsedMs = 1_200L)
        evaluator.removeById("o1")

        val snap = evaluator.snapshot(1_300L)
        assertEquals(OfferOverlayMode.SINGLE, snap.mode)
        assertEquals(listOf("o2"), snap.visible.map { it.localOfferId })
    }
}
