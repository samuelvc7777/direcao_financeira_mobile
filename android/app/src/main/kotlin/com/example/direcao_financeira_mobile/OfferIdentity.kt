package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import java.text.Normalizer
import kotlin.math.roundToInt

enum class OfferCaptureSource(val code: String) {
    LIVE("live"),
    GOOGLE_PHOTOS("photos"),
    SIMULATION("simulation");

    val isSimulation: Boolean
        get() = this != LIVE
}

object OfferPriceParser {
    fun toCents(raw: String?): Int {
        if (raw.isNullOrBlank()) return 0
        val clean = raw.filter { it.isDigit() || it == ',' || it == '.' }
        if (clean.isBlank()) return 0

        val normalized = when {
            ',' in clean && '.' in clean -> {
                val lastComma = clean.lastIndexOf(',')
                val lastDot = clean.lastIndexOf('.')
                if (lastComma > lastDot) {
                    clean.replace(".", "").replace(',', '.')
                } else {
                    clean.replace(",", "")
                }
            }
            ',' in clean -> clean.replace(',', '.')
            else -> {
                val dotParts = clean.split('.')
                if (dotParts.size == 2 && dotParts[1].length <= 2) {
                    clean
                } else {
                    clean.replace(".", "")
                }
            }
        }
        val value = normalized.toDoubleOrNull() ?: return 0
        return if (value.isFinite() && value > 0.0) (value * 100.0).roundToInt() else 0
    }
}

data class OfferRecord(
    val localOfferId: String,
    val captureId: Long,
    val platform: String,
    val source: OfferCaptureSource,
    val detectedAtEpochMs: Long,
    val grossValueCents: Int,
    val pickupKm: Double?,
    val pickupMinutes: Int?,
    val tripKm: Double?,
    val tripMinutes: Int?,
    val totalKm: Double,
    val totalMinutes: Int,
    val originAddress: String?,
    val destinationAddress: String?,
    val passengerRating: Double?,
    val rideType: String?,
    val externalOfferId: String? = null,
    val indicators: Map<String, Any> = emptyMap(),
    val status: String = "PENDENTE",
) {
    fun toPayloadMap(base: Map<String, Any>): Map<String, Any> {
        val result = base.toMutableMap()
        result["local_offer_id"] = localOfferId
        result["capture_id"] = captureId
        result["platform_name"] = platform
        result["app"] = platform
        result["capture_source"] = source.code
        result["detected_at_epoch_ms"] = detectedAtEpochMs
        result["gross_value_cents"] = grossValueCents
        result["offer_status"] = status
        pickupKm?.let { result["pickup_km"] = it }
        pickupMinutes?.let { result["pickup_minutes"] = it }
        tripKm?.let { result["trip_km"] = it }
        tripMinutes?.let { result["trip_minutes"] = it }
        externalOfferId?.let { result["external_offer_id"] = it }
        if (indicators.isNotEmpty()) result["indicators"] = indicators
        return result
    }
}

object OfferIdentity {
    fun fromOfferData(
        captureId: Long,
        platform: String,
        source: OfferCaptureSource,
        detectedAtEpochMs: Long,
        offerData: Map<String, Any>,
        legs: Map<*, *>? = null,
        indicators: Map<String, Any> = emptyMap(),
        status: String = "PENDENTE",
    ): OfferRecord {
        val canonical = canonicalPlatform(platform)
        val priceCents = (offerData["gross_value_cents"] as? Number)?.toInt()
            ?: OfferPriceParser.toCents(offerData["valor_bruto"]?.toString())
        val ratingRaw = offerData["avaliacao"]?.toString()
            ?.replace("\u2605", "")
            ?.replace("\u2B50", "")
            ?.replace(',', '.')
            ?.trim()
        val rating = ratingRaw?.toDoubleOrNull()?.takeIf { it in 0.0..5.0 }
        val totalKm = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val totalMinutes = (offerData["minutos_total"] as? Number)?.toInt() ?: 0
        val pickupKm = (legs?.get("pickup_km") as? Number)?.toDouble()
            ?: (offerData["pickup_km"] as? Number)?.toDouble()
        val pickupMinutes = (legs?.get("pickup_minutes") as? Number)?.toInt()
            ?: (offerData["pickup_minutes"] as? Number)?.toInt()
        val tripKm = (legs?.get("trip_km") as? Number)?.toDouble()
            ?: (offerData["trip_km"] as? Number)?.toDouble()
        val tripMinutes = (legs?.get("trip_minutes") as? Number)?.toInt()
            ?: (offerData["trip_minutes"] as? Number)?.toInt()
        val existingId = offerData["local_offer_id"]?.toString()?.takeIf { it.isNotBlank() }
        val localId = existingId ?: "${source.code}-${canonical.lowercase()}-$captureId"

        return OfferRecord(
            localOfferId = localId,
            captureId = captureId,
            platform = canonical,
            source = source,
            detectedAtEpochMs = detectedAtEpochMs,
            grossValueCents = priceCents,
            pickupKm = pickupKm,
            pickupMinutes = pickupMinutes,
            tripKm = tripKm,
            tripMinutes = tripMinutes,
            totalKm = totalKm,
            totalMinutes = totalMinutes,
            originAddress = offerData["origin_address"]?.toString()?.trim()?.ifBlank { null },
            destinationAddress = offerData["destination_address"]?.toString()?.trim()?.ifBlank { null },
            passengerRating = rating,
            rideType = offerData["tipo_corrida"]?.toString()?.trim()?.ifBlank { null },
            externalOfferId = (offerData["external_offer_id"] ?: offerData["offer_id"])
                ?.toString()?.trim()?.ifBlank { null },
            indicators = indicators,
            status = status,
        )
    }

    fun canonicalPlatform(raw: String?): String {
        val trimmed = raw?.trim().orEmpty()
        return when {
            trimmed.equals("MoveSj", ignoreCase = true) || trimmed.equals("move", ignoreCase = true) -> "MoveSj"
            trimmed.equals("MeLevaSJ", ignoreCase = true) || trimmed.equals("me leva sj", ignoreCase = true) -> "MeLevaSJ"
            trimmed.equals("GooglePhotos", ignoreCase = true) -> "GooglePhotos"
            trimmed.contains("uber", ignoreCase = true) -> "Uber"
            trimmed.contains("99", ignoreCase = true) -> "99"
            trimmed.isBlank() -> "App"
            else -> trimmed
        }
    }
}

/**
 * Classifies the actual platform visible in an OCR snapshot without blindly trusting
 * the package that originally emitted the accessibility event.
 */
object OfferPlatformClassifier {
    private val accents = Regex("""\p{M}+""")
    private val routePair = Regex("""\d+\s*min(?:utos?)?\s*\(""", RegexOption.IGNORE_CASE)
    private val uberMarker = Regex(
        """\b(?:\d?uber\s*(?:x|comfort|black|moto|flash|green|xl|bag|priority)?|comfort|black)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val ninetyNineMarker = Regex(
        """\b(?:99\s*(?:pop|plus|moto|negocia|taxi|pro)|perfil|corridas|pgto|cpf verif|prioritario|preco x|aceitar por|nao afeta a ta|tarifa base dinamica|maquina cartao|passageiro novo)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val moveSjStrongMarker = Regex(
        """\b(?:movesj|move\s+sj|deslize para aceitar|deslize para recusar|endereco de origem|endereco de destino|numero da? viagem)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val moveSjMetricMarker = Regex(
        """\b\d+(?:[.,]\d+)?\s*km\s*\(\s*r\$\s*\d+(?:[.,]\d+)?\s*/\s*km\s*\)""",
        RegexOption.IGNORE_CASE,
    )
    private val meLevaBrandMarker = Regex("""\bme\s*leva\s*sj\b""", RegexOption.IGNORE_CASE)

    fun classify(rawText: String, lines: List<OcrLine>, platformHint: String? = null): String? {
        if (rawText.isBlank() && lines.isEmpty()) return null
        val normalizedLines = OfferOcrLines.normalize(lines)
        val joined = normalizedLines.joinToString("\n") { it.text }.ifBlank { rawText }
        val plain = stripAccents(joined.lowercase())

        val hasPrice = plain.contains("r$") || plain.contains("rs ")
        if (!hasPrice) return null

        val isMoveSj = moveSjStrongMarker.containsMatchIn(plain) ||
            (moveSjMetricMarker.containsMatchIn(plain) && plain.contains("aceitar"))
        val routes = routePair.findAll(joined).take(3).toList()
        val header = if (routes.isNotEmpty()) {
            stripAccents(joined.substring(0, routes.first().range.first).lowercase())
        } else {
            plain
        }

        val hintCanonical = platformHint?.let { OfferIdentity.canonicalPlatform(it) }
        val isUber = uberMarker.containsMatchIn(header)
        val hasStrong99Marker = ninetyNineMarker.containsMatchIn(header) || plain.contains("aceitar por r$")
        // A floating 99 bubble alone must never reclassify an Uber window without strong 99 markers.
        val allowBare99 = !isUber && hintCanonical != "Uber"
        val is99 = hasStrong99Marker ||
            (allowBare99 && header.lineSequence().any { it.trim() == "99" })
        val hasMeLevaSignature = meLevaBrandMarker.containsMatchIn(plain) ||
            (routes.isEmpty() && !isMoveSj && plain.contains("embarque") && plain.contains("destino"))

        val candidates = buildSet {
            if (isMoveSj) add("MoveSj")
            if (routes.isNotEmpty()) {
                if (isUber) add("Uber")
                if (is99) add("99")
            } else if (!isMoveSj) {
                if (isUber && !is99 && !hasMeLevaSignature) add("Uber")
                if (is99 && !isUber && !hasMeLevaSignature) add("99")
            }
            if (hasMeLevaSignature && !isMoveSj && !isUber && !is99) add("MeLevaSJ")
        }

        return candidates.singleOrNull()
    }

    private fun stripAccents(value: String): String =
        Normalizer.normalize(value, Normalizer.Form.NFD).replace(accents, "")
}
