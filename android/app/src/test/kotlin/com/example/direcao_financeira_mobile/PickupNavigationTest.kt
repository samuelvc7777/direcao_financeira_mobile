package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class PickupNavigationTest {
    private fun line(text: String, y: Int, x: Int = 175, width: Int = 350) =
        PickupNavigation.Line(text, x, y, x + width, y + 30)
    private val turn = listOf(
        line("Rua Ouro Preto para Rua", 112), line("325 m", 175, 50),
        line("Edmundo Loures", 175), line("Rua Edmundo Loures", 563),
    )
    private val preview = turn + listOf(
        line("Rua Vinte e Um de Abril, 480", 277), line("- Colônia do Marçal", 332),
        line("São João del Rei - MG,", 384), line("36302-014", 432),
        line("Navegar", 1250, 532), line("O usuário pode gravar áudio", 1360),
    )
    private val footer = listOf(
        line("6 min", 1390, 206, 110), line("2,2 km", 1392, 398, 125),
        line("Encontro com Joao", 1450, 213, 294),
    )

    @Test fun photoNoticeShowsOnlyPickupMetricsEvenWithoutACachedOffer() {
        val signal = PickupNavigation.detect("GooglePhotos", footer, 1600)!!
        assertEquals("Uber · Embarque detectado · 6 min · 2,2 km", PickupNavigation.description(signal))
        val panel = PickupNavigation.detect("GooglePhotos", preview, 1600)!!
        assertEquals("Uber · Embarque detectado · Endereço identificado", PickupNavigation.description(panel))
    }

    @Test fun googlePhotosPreviewReadsNumberedPostalPanelOnly() {
        val signal = PickupNavigation.detect("GooglePhotos", preview, 1600)!!
        assertEquals("rua vinte e um de abril, 480", signal["address"])
        assertEquals(true, signal["photo"])
        assertNull(signal["km"])
        assertNull(PickupNavigation.detect("99", preview, 1600))
    }

    @Test fun ignoresTurnsMapAndUnverifiedAddress() {
        val missing = preview.filterNot { it.text.contains("480") }
        val noise = listOf(line("Rua Errada, 10", 733), line("Rua Ouro Preto para Rua A, 50", 274))
        assertNull(PickupNavigation.detect("GooglePhotos", missing + noise, 1600)!!["address"])
        assertNull(PickupNavigation.detect("Uber", turn + line("Navegar", 1250), 1600))
    }

    @Test fun readsSeparateFooterFieldsWithoutForwardingNameOrMap() {
        val signal = PickupNavigation.detect("GooglePhotos", turn + footer, 1600)!!
        assertEquals(mapOf("platform" to "Uber", "photo" to true, "minutes" to 6, "km" to 2.2), signal)
        val cropped = footer.map { it.copy(top = it.top - 560, bottom = it.bottom - 560) }
        assertEquals(2.2, PickupNavigation.detect("Uber", cropped, 1040)!!["km"])
    }

    @Test fun rejectsOfferCancellationAndAmbiguousMetrics() {
        for (text in listOf("Aceitar", "R$ 20,20", "Viagem cancelada")) {
            assertNull(PickupNavigation.detect("Uber", footer + line(text, 750), 1600))
        }
        assertNull(PickupNavigation.detect("Uber", footer + line("3 km", 1395), 1600)!!["km"])
        assertNull(PickupNavigation.detect("99", footer, 1600))
    }

    @Test fun independent99MarkerAndMeters() {
        val lines = listOf(line("3 min • 240 m", 1380), line("Cheguei ao embarque", 1430))
        val signal = PickupNavigation.detect("99", lines, 1600)!!
        assertEquals(0.24, signal["km"])
        assertEquals("99", signal["platform"])
        assertNull(PickupNavigation.detect("Uber", lines, 1600))
        assertNull(PickupNavigation.detect("GooglePhotos", lines + footer, 1600))
    }
}
