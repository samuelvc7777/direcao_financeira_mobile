package com.example.direcao_financeira_mobile

import org.junit.Assert.assertEquals
import org.junit.Test

class DistanceFormatTest {
    @Test
    fun `corrige ruido IEEE-754 e mantem centesimos reais`() {
        assertEquals("6,6", DistanceFormat.formatKm(2.2 + 4.4))
        assertEquals("6,6", DistanceFormat.formatKm(6.6000000000000005))
        assertEquals("7,0", DistanceFormat.formatKm(7.0))
        assertEquals("6,65", DistanceFormat.formatKm(6.65))
        assertEquals("0,85", DistanceFormat.formatKm(0.85))
        assertEquals("0,24", DistanceFormat.formatKm(0.24))
        assertEquals("1,2", DistanceFormat.formatKm("1.2000000000000002"))
        assertEquals(6.6, DistanceFormat.roundKm(2.2 + 4.4), 0.0)
        assertEquals(0.24, DistanceFormat.roundKm(0.24), 0.0)
    }

    @Test
    fun `lida com valores invalidos`() {
        assertEquals("0,0", DistanceFormat.formatKm(Double.NaN))
        assertEquals("0,0", DistanceFormat.formatKm(Double.POSITIVE_INFINITY))
        assertEquals(0.0, DistanceFormat.roundKm(Double.NaN), 0.0)
        assertEquals("", DistanceFormat.formatKm(null))
    }
}
