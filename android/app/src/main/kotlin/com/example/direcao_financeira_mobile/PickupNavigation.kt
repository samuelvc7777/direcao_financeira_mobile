package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

/** Extract only the signals needed for matching. Never forward the OCR frame or rider name. */
internal object PickupNavigation {
    data class Line(val text: String, val left: Int, val top: Int, val right: Int, val bottom: Int)
    private val meeting = Regex("""\bencontro com [a-z]{2,}\b""")
    private val pickup99 = Regex("""\b(cheguei (ao|no) embarque|ir para o embarque|a caminho do embarque|cheguei ao local)\b""")
    private val pickup99ArriveBefore = Regex("""\bchegue antes de\b""")
    private val pickupMoveSj = Regex("""\b(cheguei (no|ao) local de embarque|cheguei (ao|no) embarque|a caminho do embarque|iniciar viagem|passageiro aguardando)\b""")
    private val pickupMeLeva = Regex("""\b(iniciar corrida|cheguei (ao|no) embarque|a caminho do embarque)\b""")
    private val externalNavCue = Regex("""\b(sair|chegada|recentralizar|parar|waze|adicionar parada|visao geral|tempo similar|tempo parecido|pesquisar no trajeto|em seguida|em direcao a|km/h)\b""")
    private val blocked = Regex("""\b(aceitar|selecionar|recusar|nova oferta|radar de viagens|cancelad[ao]|expirou|recusad[ao]|buscando viagens|procurando corridas|deslize para aceitar)\b|r\$""")
    private val minutes = Regex("""\b(\d{1,3})\s*min(?:utos?)?\b""")
    private val externalDuration = Regex("""\b(?:(\d{1,2})\s*h(?:\s*(\d{1,2})\s*(?:min(?:utos?)?)?)?|(\d{1,3})\s*min(?:utos?)?)\b""")
    private val arrivalClock = Regex("""\b(?:[01]?\d|2[0-3]):[0-5]\d\b""")
    private val distance = Regex("""\b(\d+(?:[.,]\d+)?)\s*(km|m)(?![\p{L}\d]|\s*/)""")
    private val street = Regex("""^(?:rua|r\.?|avenida|av\.?|travessa|alameda|praca)\s+.+?,?\s+\d{1,6}\b""")
    private val turn = Regex("""\b(para|vire|siga|entre|direita|esquerda|retorne)\b""")
    private val postalCode = Regex("""\b\d{5}[- ]?\d{3}\b""")
    private val accents = Regex("""\p{M}+""")
    private val spaces = Regex("""\s+""")

    fun description(signal: Map<String, Any>): String {
        val rawPlatform = signal["platform"]?.toString()
        val label = if (rawPlatform == "GoogleMaps") "Google Maps" else rawPlatform
        val prefix = "$label · Embarque detectado"
        val minutes = signal["minutes"]
        val km = signal["km"] as? Double
        return when {
            minutes != null && km != null -> "$prefix · $minutes min · ${DistanceFormat.formatKm(km)} km"
            signal["address"] != null -> "$prefix · Endereço identificado"
            else -> prefix
        }
    }

    fun detect(
        source: String,
        lines: List<Line>,
        height: Int,
        candidatePlatforms: List<String> = emptyList(),
    ): Map<String, Any>? {
        if (height <= 0) return null
        val normalized = lines.map {
            it.copy(text = Normalizer.normalize(it.text.lowercase(), Normalizer.Form.NFD)
                .replace(accents, "").replace(spaces, " ").trim())
        }
        if (normalized.any { blocked.containsMatchIn(it.text) }) return null
        val footer = normalized.filter { it.top >= height * 0.56 }
        if (source == "Waze" || source == "GoogleMaps") {
            return detectExternalNav(
                platform = source,
                footer = footer,
                height = height,
                candidatePlatforms = candidatePlatforms,
                fromPhotos = false,
            )
        }
        val meetings = footer.filter { meeting.containsMatchIn(it.text) }
        val explicitMarkers99 = footer.filter { pickup99.containsMatchIn(it.text) }
        val arriveBeforeMarkers99 = footer.filter { pickup99ArriveBefore.containsMatchIn(it.text) }
        val usedArriveBefore99 = explicitMarkers99.isEmpty() && arriveBeforeMarkers99.size == 1
        val markers99 = if (explicitMarkers99.isNotEmpty()) explicitMarkers99 else arriveBeforeMarkers99
        val markersMoveSj = footer.filter { pickupMoveSj.containsMatchIn(it.text) }
        val markersMeLeva = footer.filter { pickupMeLeva.containsMatchIn(it.text) }
        val preview = footer.any { it.text.contains("navegar") } &&
            footer.any { it.text.contains("gravar audio") }
        val hasMoveBrand = normalized.any { it.text.contains("movesj") || it.text.contains("move sj") }
        val hasMeLevaBrand = normalized.any { it.text.contains("me leva sj") || it.text.contains("melevasj") }

        val platform = when {
            markers99.isNotEmpty() && (meetings.isNotEmpty() || preview) -> return null
            meetings.size == 1 || preview -> "Uber"
            source == "MoveSj" && markersMoveSj.size == 1 -> "MoveSj"
            source == "MeLevaSJ" && markersMeLeva.size == 1 -> "MeLevaSJ"
            source == "GooglePhotos" && hasMoveBrand && markersMoveSj.size == 1 -> "MoveSj"
            source == "GooglePhotos" && hasMeLevaBrand && markersMeLeva.size == 1 -> "MeLevaSJ"
            markers99.size == 1 -> "99"
            source == "GooglePhotos" && normalized.any { externalNavCue.containsMatchIn(it.text) } -> {
                val navPlatform = if (normalized.any {
                    it.text.contains("waze") || it.text.contains("tempo parecido") || it.text.contains("em seguida")
                }) "Waze" else "GoogleMaps"
                return detectExternalNav(
                    platform = navPlatform,
                    footer = footer,
                    height = height,
                    candidatePlatforms = candidatePlatforms.ifEmpty {
                        listOf("Uber", "99", "MoveSj", "MeLevaSJ")
                    },
                    fromPhotos = true,
                )
            }
            else -> return null
        }
        if (source != "GooglePhotos" && source != platform) return null

        val signal = mutableMapOf<String, Any>("platform" to platform, "photo" to (source == "GooglePhotos"))
        if (platform == "Uber" && preview && meetings.isEmpty()) {
            val header = normalized.filter { it.top < height * 0.36 }
            val zip = header.singleOrNull { postalCode.containsMatchIn(it.text) }
            if (zip != null) {
                val address = header.filter { line ->
                    val h = (line.bottom - line.top).coerceAtLeast(1)
                    zip.top - line.top in 0..(7 * h) && abs(line.left - zip.left) <= 2 * h &&
                        street.containsMatchIn(line.text) && !turn.containsMatchIn(line.text) &&
                        !distance.containsMatchIn(line.text)
                }.singleOrNull()
                if (address != null) signal["address"] = street.find(address.text)!!.value
            }
            return signal
        }

        val marker = when (platform) {
            "Uber" -> meetings.singleOrNull()
            "99" -> markers99.singleOrNull()
            "MoveSj" -> markersMoveSj.singleOrNull()
            "MeLevaSJ" -> markersMeLeva.singleOrNull()
            else -> null
        } ?: return null

        val h = (marker.bottom - marker.top).coerceAtLeast(1)
        val nearby = footer.filter {
            abs(it.top - marker.top) <= 4 * h && it.right >= marker.left - h && it.left <= marker.right + h
        }
        val eta = nearby.filter { minutes.containsMatchIn(it.text) }.singleOrNull()
            ?: return if (usedArriveBefore99) null else signal
        val km = nearby.filter {
            abs(it.top - eta.top) <= h && distance.containsMatchIn(it.text)
        }.singleOrNull() ?: return if (usedArriveBefore99) null else signal
        val timeMatch = minutes.findAll(eta.text).singleOrNull()
            ?: return if (usedArriveBefore99) null else signal
        val distMatch = distance.findAll(km.text).singleOrNull()
            ?: return if (usedArriveBefore99) null else signal
        val value = distMatch.groupValues[1].replace(',', '.').toDoubleOrNull()
            ?: return if (usedArriveBefore99) null else signal
        signal["minutes"] = timeMatch.groupValues[1].toInt()
        signal["km"] = if (distMatch.groupValues[2] == "m") value / 1000.0 else value
        return signal
    }

    private fun detectExternalNav(
        platform: String,
        footer: List<Line>,
        height: Int,
        candidatePlatforms: List<String>,
        fromPhotos: Boolean,
    ): Map<String, Any>? {
        val bottomCard = footer.filter { it.top >= height * 0.72 }
        return extractExternalNavCluster(platform, bottomCard, candidatePlatforms, fromPhotos)
            ?: extractExternalNavCluster(platform, footer, candidatePlatforms, fromPhotos)
    }

    private fun extractExternalNavCluster(
        platform: String,
        footer: List<Line>,
        candidatePlatforms: List<String>,
        fromPhotos: Boolean,
    ): Map<String, Any>? {
        val durationHits = footer.flatMap { line ->
            externalDuration.findAll(line.text).map { line to it }.toList()
        }
        val distanceHits = footer.flatMap { line ->
            distance.findAll(line.text).map { line to it }.toList()
        }
        val clockLines = footer.filter { arrivalClock.containsMatchIn(it.text) }
        val (durLine, durMatch) = durationHits.singleOrNull() ?: return null
        val (distLine, distMatch) = distanceHits.singleOrNull() ?: return null
        if (clockLines.isEmpty()) return null

        val durH = (durLine.bottom - durLine.top).coerceAtLeast(1)
        val distH = (distLine.bottom - distLine.top).coerceAtLeast(1)
        if (abs(distLine.top - durLine.top) > 4 * maxOf(durH, distH)) return null
        val nearbyClock = clockLines.any { clockLine ->
            val clockH = (clockLine.bottom - clockLine.top).coerceAtLeast(1)
            abs(clockLine.top - durLine.top) <= 4 * maxOf(durH, clockH)
        }
        if (!nearbyClock) return null

        val totalMinutes = if (durMatch.groupValues[3].isNotEmpty()) {
            durMatch.groupValues[3].toIntOrNull() ?: return null
        } else {
            val hours = durMatch.groupValues[1].toIntOrNull() ?: return null
            val mins = durMatch.groupValues[2].toIntOrNull() ?: 0
            hours * 60 + mins
        }
        val rawDist = distMatch.groupValues[1].replace(',', '.').toDoubleOrNull() ?: return null
        val distanceKm = if (distMatch.groupValues[2] == "m") rawDist / 1000.0 else rawDist
        if (totalMinutes <= 0 || distanceKm <= 0.0 || !distanceKm.isFinite()) return null

        return buildMap {
            put("platform", platform)
            put("photo", fromPhotos)
            put("external_nav", true)
            put("minutes", totalMinutes)
            put("km", distanceKm)
            if (candidatePlatforms.isNotEmpty()) put("candidate_platforms", candidatePlatforms)
        }
    }
}
