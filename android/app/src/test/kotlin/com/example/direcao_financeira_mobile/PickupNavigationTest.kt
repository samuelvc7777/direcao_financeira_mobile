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

    @Test fun detects99ArriveBeforeNavigationScreenAndSplitTimeLine() {
        val topCard = listOf(
            line("14 m", 190, 60, 120),
            line("Praça Emb. Gastão da Cunha/R. Dr. Ribeiro", 130, 210, 480),
            line("Ir", 320, 330, 80),
        )
        val nav99Single = topCard + listOf(
            line("6 min · 1,6 km", 1410, 240, 260),
            line("Chegue antes de 22:34", 1460, 200, 340),
        )
        val signal = PickupNavigation.detect("99", nav99Single, 1600)!!
        assertEquals(mapOf("platform" to "99", "photo" to false, "minutes" to 6, "km" to 1.6), signal)

        val nav99Split = topCard + listOf(
            line("4 min · 1,4 km", 1410, 240, 260),
            line("Chegue antes de", 1460, 200, 220),
            line("22:34", 1460, 430, 90),
        )
        val photoSignal = PickupNavigation.detect("GooglePhotos", nav99Split, 1600)!!
        assertEquals(mapOf("platform" to "99", "photo" to true, "minutes" to 4, "km" to 1.4), photoSignal)
        assertEquals("99 · Embarque detectado · 4 min · 1,4 km", PickupNavigation.description(photoSignal))

        assertNull(PickupNavigation.detect("Uber", nav99Single, 1600))
        assertNull(PickupNavigation.detect("GooglePhotos", nav99Single + footer, 1600))
        assertNull(PickupNavigation.detect("99", topCard + line("Chegue antes de 22:34", 1460, 200, 340), 1600))
    }

    @Test fun prefersExplicit99PickupMarkerWhenBothAppear() {
        val lines = listOf(
            line("3 min · 0,9 km", 1330, 200, 260),
            line("Cheguei ao embarque", 1380, 200, 320),
            line("Chegue antes de 22:34", 1460, 200, 340),
        )
        val signal = PickupNavigation.detect("99", lines, 1600)!!
        assertEquals("99", signal["platform"])
        assertEquals(3, signal["minutes"])
        assertEquals(0.9, signal["km"] as Double, 0.001)
    }

    @Test fun detects99AfterOwnActiveRideOverlayIsFilteredOut() {
        val raw = listOf(
            com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine("11 m", 60, 190, 180, 220),
            com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine("R$ 22,09", 490, 490, 620, 520),
            com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine("Até o embarque", 490, 525, 650, 555),
            com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine("4 min · 1,4 km", 240, 1410, 500, 1440),
            com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine("Chegue antes de 22:34", 200, 1460, 540, 1490),
        )
        val unfiltered = raw.map { PickupNavigation.Line(it.text, it.left, it.top, it.right, it.bottom) }
        assertNull(PickupNavigation.detect("99", unfiltered, 1600))

        val pillRect = OverlayLineFilter.scale(
            ScreenBounds(470, 470, 700, 580),
            screenWidth = 720,
            screenHeight = 1600,
            imageWidth = 720,
            imageHeight = 1600,
        )
        val filtered = OverlayLineFilter.filter(raw, listOf(pillRect))
            .map { PickupNavigation.Line(it.text, it.left, it.top, it.right, it.bottom) }
        val signal = PickupNavigation.detect("99", filtered, 1600)!!
        assertEquals(4, signal["minutes"])
        assertEquals(1.4, signal["km"] as Double, 0.001)
    }

    @Test fun detectsWazeActiveNavigationFooterAndIgnoresSpeedometer() {
        val waze = listOf(
            line("22:24", 40, 40, 100),
            line("14 m", 190, 60, 120),
            line("Rua Santo Antônio", 190, 220, 320),
            line("60 km/h", 1320, 30, 150),
            line("4 min", 1420, 220, 120),
            line("1,4 km · 22:28", 1470, 180, 260),
        )
        val signal = PickupNavigation.detect(
            "Waze",
            waze,
            1600,
            candidatePlatforms = listOf("99"),
        )!!
        assertEquals("Waze", signal["platform"])
        assertEquals(false, signal["photo"])
        assertEquals(true, signal["external_nav"])
        assertEquals(4, signal["minutes"])
        assertEquals(1.4, signal["km"] as Double, 0.001)
        assertEquals(listOf("99"), signal["candidate_platforms"])
        assertEquals("Waze · Embarque detectado · 4 min · 1,4 km", PickupNavigation.description(signal))
    }

    @Test fun detectsGoogleMapsActiveNavigationWithHoursAndMeters() {
        val maps = listOf(
            line("500 m", 180, 60, 120),
            line("Av. Leite de Castro", 180, 210, 320),
            line("50 km/h", 1320, 40, 140),
            line("Sair", 1440, 40, 90),
            line("1 h 05 min", 1420, 200, 190),
            line("850 m · 23:30", 1465, 200, 240),
        )
        val signal = PickupNavigation.detect(
            "GoogleMaps",
            maps,
            1600,
            candidatePlatforms = listOf("Uber", "99"),
        )!!
        assertEquals("GoogleMaps", signal["platform"])
        assertEquals(true, signal["external_nav"])
        assertEquals(65, signal["minutes"])
        assertEquals(0.85, signal["km"] as Double, 0.001)
        assertEquals(listOf("Uber", "99"), signal["candidate_platforms"])
        assertEquals("Google Maps · Embarque detectado · 65 min · 0,85 km", PickupNavigation.description(signal))
    }

    @Test fun rejectsExternalNavWithoutArrivalTimeOrWithAmbiguousEtasOrOffer() {
        val missingClock = listOf(
            line("4 min", 1420, 220, 120),
            line("1,4 km", 1470, 220, 140),
        )
        assertNull(PickupNavigation.detect("Waze", missingClock, 1600))

        val ambiguous = listOf(
            line("4 min", 1420, 120, 120),
            line("1,4 km", 1465, 120, 120),
            line("8 min", 1420, 360, 120),
            line("3,1 km", 1465, 360, 120),
            line("22:30", 1500, 240, 120),
        )
        assertNull(PickupNavigation.detect("GoogleMaps", ambiguous, 1600))

        val withOffer = listOf(
            line("Aceitar", 900, 200, 180),
            line("4 min · 1,4 km · 22:28", 1440, 180, 360),
        )
        assertNull(PickupNavigation.detect("Waze", withOffer, 1600))

        val onlySpeed = listOf(
            line("4 min", 1420, 220, 120),
            line("60 km/h", 1465, 220, 140),
            line("22:28", 1505, 220, 120),
        )
        assertNull(PickupNavigation.detect("GoogleMaps", onlySpeed, 1600))
    }

    @Test fun googlePhotosDetectsExternalNavOnlyWithExplicitNavCue() {
        val withCue = listOf(
            line("Sair", 1440, 40, 90),
            line("6 min", 1420, 200, 120),
            line("2,2 km · 22:34", 1465, 200, 260),
        )
        val signal = PickupNavigation.detect("GooglePhotos", withCue, 1600)!!
        assertEquals("GoogleMaps", signal["platform"])
        assertEquals(true, signal["photo"])
        assertEquals(true, signal["external_nav"])
        assertEquals(6, signal["minutes"])
        assertEquals(2.2, signal["km"] as Double, 0.001)

        val withoutCue = listOf(
            line("6 min", 1420, 200, 120),
            line("2,2 km · 22:34", 1465, 200, 260),
        )
        assertNull(PickupNavigation.detect("GooglePhotos", withoutCue, 1600))
    }

    @Test fun matchesRealGoogleMapsAndWazeScreenshots() {
        val realMaps = listOf(
            line("15:39", 40, 40, 100),
            line("em direção a R. Avelino", 110, 170, 420),
            line("C de Miranda", 160, 170, 280),
            line("Depois,", 230, 80, 160),
            line("Tempo similar", 560, 380, 220),
            line("Tempo similar", 1210, 20, 220),
            line("km/h", 1270, 50, 80),
            line("17min", 1405, 290, 160),
            line("7,0 km • 15:56", 1465, 240, 260),
        )
        val mapsLive = PickupNavigation.detect("GoogleMaps", realMaps, 1600, listOf("99"))!!
        assertEquals("GoogleMaps", mapsLive["platform"])
        assertEquals(17, mapsLive["minutes"])
        assertEquals(7.0, mapsLive["km"] as Double, 0.001)
        val mapsPhoto = PickupNavigation.detect("GooglePhotos", realMaps, 1600)!!
        assertEquals(true, mapsPhoto["external_nav"])
        assertEquals(17, mapsPhoto["minutes"])
        assertEquals(7.0, mapsPhoto["km"] as Double, 0.001)

        val realWaze = listOf(
            line("15:38", 40, 40, 100),
            line("350 m", 110, 180, 140),
            line("R. Edmundo Loures", 170, 180, 320),
            line("em seguida", 250, 30, 180),
            line("Tempo parecido", 590, 150, 260),
            line("1", 1210, 75, 40),
            line("km/h", 1250, 65, 80),
            line("R. Getúlio Vargas", 1250, 230, 260),
            line("15:56", 1405, 285, 150),
            line("18 min • 7 km", 1465, 225, 260),
        )
        val wazeLive = PickupNavigation.detect("Waze", realWaze, 1600, listOf("Uber", "99"))!!
        assertEquals("Waze", wazeLive["platform"])
        assertEquals(18, wazeLive["minutes"])
        assertEquals(7.0, wazeLive["km"] as Double, 0.001)
        val wazePhoto = PickupNavigation.detect("GooglePhotos", realWaze, 1600)!!
        assertEquals(true, wazePhoto["external_nav"])
        assertEquals(18, wazePhoto["minutes"])
        assertEquals(7.0, wazePhoto["km"] as Double, 0.001)
    }

    @Test fun externalNavPrefersBottomCardOverMidScreenMapLabel() {
        val wazeWithMapNoise = listOf(
            line("500 m", 980, 200, 120),
            line("15:56", 1405, 285, 150),
            line("18 min • 7 km", 1465, 225, 260),
        )
        val signal = PickupNavigation.detect("Waze", wazeWithMapNoise, 1600, listOf("99"))!!
        assertEquals(18, signal["minutes"])
        assertEquals(7.0, signal["km"] as Double, 0.001)
    }
}
