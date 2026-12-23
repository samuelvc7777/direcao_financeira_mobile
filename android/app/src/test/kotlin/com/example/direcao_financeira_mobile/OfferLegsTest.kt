package com.example.direcao_financeira_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class OfferLegsTest {
    private val uber = mapOf("platform_name" to "Uber", "minutos_total" to 19, "km_total" to 8.2)

    @Test fun splitsUberRoute() {
        val data = OfferLegs.extract(uber, listOf("7 min (2,2 km)", "12 min (6 km)"))
        assertEquals(mapOf("pickup_minutes" to 7, "pickup_km" to 2.2,
            "trip_minutes" to 12, "trip_km" to 6.0), data["offer_legs"])
    }

    @Test fun converts99Meters() {
        val data = OfferLegs.extract(uber + ("platform_name" to "99"),
            listOf("7 min (2I0 m)", "12 min (7,99 km)"))
        assertEquals(0.21, (data["offer_legs"] as Map<*, *>)["pickup_km"])
    }

    @Test fun ignoresAmbiguousAndIncompleteRoutes() {
        val first = "7 min (2,2 km)"
        val second = "12 min (6 km)"
        assertTrue(OfferLegs.extract(uber, listOf(first)).isEmpty())
        assertTrue(OfferLegs.extract(uber, listOf(first, second, second)).isEmpty())
        assertTrue(OfferLegs.extract(uber, listOf(first, "12 min (7 km)")).isEmpty())
    }
}
