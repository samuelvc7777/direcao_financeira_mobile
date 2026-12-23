package com.example.direcao_financeira_mobile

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
