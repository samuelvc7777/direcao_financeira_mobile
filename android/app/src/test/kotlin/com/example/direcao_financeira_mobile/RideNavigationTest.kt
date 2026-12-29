package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class RideNavigationTest {
    private val accepted = mapOf("phase" to "ACCEPTED", "origin" to "Rua A", "destination" to "Rua B")
    private val pickup = accepted + ("pickupStarted" to true)

    @Test fun usesOnlyTheCurrentLeg() {
        assertNull(RideNavigation.address(accepted))
        assertEquals("Rua A", RideNavigation.address(pickup))
        assertEquals("Rua B", RideNavigation.address(pickup + ("phase" to "IN_PROGRESS")))
        assertNull(RideNavigation.address(pickup + ("phase" to "AWAITING_PAYMENT")))
    }

    @Test fun rejectsMissingAddressRatherThanOpeningTheOtherLeg() {
        for (value in listOf(null, " ", "Origem nao informada", "Não informado", "—")) {
            assertNull(RideNavigation.address(pickup + ("origin" to value)))
        }
        assertNull(RideNavigation.address(accepted + mapOf("phase" to "IN_PROGRESS", "destination" to "Destino nao informado")))
    }

    @Test fun encodesAccentsAndReservedCharacters() {
        val address = "São João & A+B #1"
        val encoded = "S%C3%A3o%20Jo%C3%A3o%20%26%20A%2BB%20%231"
        assertEquals("https://www.waze.com/ul?q=$encoded&navigate=yes", RideNavigation.WAZE.routeUrl(address))
        assertEquals("https://www.google.com/maps/dir/?api=1&destination=$encoded&travelmode=driving&dir_action=navigate", RideNavigation.MAPS.routeUrl(address))
    }
}
