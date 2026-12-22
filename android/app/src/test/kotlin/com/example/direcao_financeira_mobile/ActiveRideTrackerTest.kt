package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class ActiveRideTrackerTest {
    private var time = 0L
    private val tracker = ActiveRideTracker { time }
    private val pickup = "R. São Paulo, 120 - Centro"
    private val navigation = "Iniciar UberX\nRua Sao Paulo 120"
    private fun offer(token: Long, app: String = "Uber", origin: String = pickup, saved: Boolean = true) {
        tracker.remember(mapOf(
            "pickup_km" to 2.2, "pickup_minutes" to 6,
            "platform_name" to app, "origin_address" to origin,
            "destination_address" to "Av. Brasil, 700", "detected_at_epoch_ms" to token,
        ))
        if (saved) tracker.saved(token, -token)
    }

    @Test fun choosesOnlyMatchingPlatformAndKeepsRideUntilRemoved() {
        offer(1)
        offer(2, "99")
        assertNull(tracker.observe("99", navigation))
        assertEquals(-2L, tracker.observe("99", "Cheguei ao embarque $pickup")?.id)
        time += 100_000
        tracker.remove(-1)
        assertEquals("R$ 30", tracker.edit(-2, mapOf("valor_bruto" to "R$ 30"))?.data?.get("valor_bruto"))
        assertEquals(-2L, tracker.active?.id)
        tracker.remove(-2)
        assertNull(tracker.active)
        assertFalse(tracker.watching("Uber"))
    }

    @Test fun requiresSavedIdAndMatchesEarlierOffer() {
        offer(1, saved = false)
        offer(2, origin = "Rua Pereira, 10")
        assertNull(tracker.observe("Uber", navigation))
        assertEquals(-1L, tracker.saved(1, -1)?.id)
    }

    @Test fun ignoresMapsOffersWrongNumbersAndAmbiguity() {
        offer(1)
        assertNull(tracker.observe("Uber", "Navegar $pickup"))
        assertNull(tracker.observe("Uber", "Aceitar $navigation"))
        assertNull(tracker.observe("Uber", navigation + "0"))
        offer(2)
        assertNull(tracker.observe("Uber", navigation))
    }

    @Test fun expirationAndRejectionInvalidateOnlyCandidates() {
        offer(1)
        offer(2, "99")
        tracker.observe("Uber", "Oferta recusada")
        assertNull(tracker.observe("Uber", navigation))
        assertTrue(tracker.watching("99"))
        time += 90_001
        assertNull(tracker.observe("99", "Cheguei ao embarque $pickup"))
        offer(3)
        tracker.observe("Uber", "", expired = true)
        assertNull(tracker.observe("Uber", navigation))
    }

    @Test fun allowsDistinctiveFullStreetWithoutHouseNumberButNotGenericStreets() {
        offer(1, origin = "Rua Marco Aurelio Stefani, Barbacena")
        offer(2, origin = "Rua Central, Centro")
        assertNull(tracker.observe("Uber", "Iniciar UberX Rua Central"))
        assertEquals(-1L, tracker.observe("Uber", "Iniciar UberX Rua Marco Aurélio Stefani")?.id)
    }

    @Test fun uberPreviewMatchesNumberedPickupInHeaderNotMapLabels() {
        offer(1, origin = "R. Vinte e Um de Abril, 480 - Centro")
        offer(2)
        val top = "Rua Ouro Preto para Rua Edmundo Loures\n325 m\nRua Vinte e Um de Abril, 480\n- Colônia do Marçal"
        val bottom = "O usuário pode gravar áudio para maior segurança"
        val raw = "$top\n$pickup\nNavegar\n$bottom"
        assertNull(tracker.observe("Uber", raw, header = "", footer = bottom))
        assertEquals(-1L, tracker.observe("Uber", raw, header = top, footer = bottom)?.id)
    }

    @Test fun uberNavigationChecksBothPickupMetricsAndMeetingLabel() {
        offer(1)
        offer(2, "99")
        val header = "Rua Ouro Preto para Rua Edmundo Loures 325 m Rua Edmundo Loures"
        fun scan(footer: String) = tracker.observe("Uber", "$header\n$footer", header = header, footer = footer)
        assertNull(scan("6 min 2,2 km"))
        assertNull(scan("Encontro com Joao"))
        assertNull(scan("6 min 4,2 km Encontro com Joao"))
        assertNull(scan("9 min 2,2 km Encontro com Joao"))
        assertEquals(-1L, scan("6 min 2,2 km\nEncontro com Joao")?.id)
    }

    @Test fun uberMeetingNeverBreaksTieOrOverridesConflictingAddress() {
        val bottom = "6 min 2,2 km Encontro com Joao"
        offer(1)
        assertNull(tracker.observe("Uber", bottom, header = "Rua Central, 50", footer = bottom))
        offer(2)
        assertNull(tracker.observe("Uber", bottom, footer = bottom))
        tracker.remove(-2)
        time += 31_000
        assertNull(tracker.observe("Uber", bottom, footer = bottom))
    }

    @Test fun inProgressRequiresDestination() {
        offer(1)
        assertNull(tracker.observe("Uber", "Viagem em andamento $pickup"))
        assertEquals(-1L, tracker.observe("Uber", "Viagem em andamento Avenida Brasil 700")?.id)
    }
}
