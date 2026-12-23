package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

internal class RideOfferDuplicateGuard(
    private val duplicateWindowMs: Long,
) {
    private val recentAcceptedOffers = mutableListOf<AcceptedOfferFingerprint>()

    fun rememberAcceptedOffer(
        offerData: Map<String, Any>,
        acceptedAtElapsed: Long,
    ) {
        pruneExpired(acceptedAtElapsed)
        recentAcceptedOffers.add(buildFingerprint(offerData, acceptedAtElapsed))

        while (recentAcceptedOffers.size > 12) {
            recentAcceptedOffers.removeAt(0)
        }
    }

    fun recentDuplicateReason(
        offerData: Map<String, Any>,
        nowElapsed: Long,
    ): String? {
        pruneExpired(nowElapsed)

        val current = buildFingerprint(offerData, nowElapsed)
        for (previous in recentAcceptedOffers.asReversed()) {
            val reason = duplicateReason(previous, current) ?: continue
            // Keep the original route as the reference, even after a partial reread.
            if (current.appKey == "uber") previous.lastSeenElapsed = nowElapsed
            return reason
        }
        return null
    }

    fun hasReliableMoveSjOfferData(offerData: Map<String, Any>): Boolean {
        val priceCents = parsePriceCents(offerData["valor_bruto"]?.toString())
        val kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val minTotal = (offerData["minutos_total"] as? Number)?.toInt() ?: 0
        val originAddress = offerData["origin_address"]?.toString().orEmpty()
        val destinationAddress = offerData["destination_address"]?.toString().orEmpty()
        val normalizedOrigin = normalizedRouteText(originAddress)
        val normalizedDestination = normalizedRouteText(destinationAddress)

        return priceCents > 0 &&
            kmTotal > 0.0 &&
            minTotal > 0 &&
            normalizedOrigin.isNotBlank() &&
            normalizedDestination.isNotBlank() &&
            normalizedOrigin != normalizedDestination &&
            hasReliableRouteEndpoint(originAddress) &&
            hasReliableRouteEndpoint(destinationAddress)
    }

    private fun pruneExpired(nowElapsed: Long) {
        recentAcceptedOffers.removeAll { nowElapsed - it.lastSeenElapsed > duplicateWindowMs }
    }

    private fun duplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (previous.appKey != current.appKey) return null
        if (current.appKey == "uber") return uberDuplicateReason(previous, current)
        if (current.appKey != "movesj") return null

        val samePrice =
            previous.priceCents > 0 &&
                current.priceCents > 0 &&
                abs(previous.priceCents - current.priceCents) <= 10
        val samePassenger =
            previous.passengerName.isNotBlank() &&
                current.passengerName.isNotBlank() &&
                previous.passengerName == current.passengerName
        val metricsClose =
            previous.kmTotal > 0.0 &&
                current.kmTotal > 0.0 &&
                previous.minutesTotal > 0 &&
                current.minutesTotal > 0 &&
                abs(previous.kmTotal - current.kmTotal) <= 0.25 &&
                abs(previous.minutesTotal - current.minutesTotal) <= 2
        val originOverlap = tokenOverlap(previous.originAddress, current.originAddress)
        val destinationOverlap = tokenOverlap(previous.destinationAddress, current.destinationAddress)
        val routeOverlap = tokenOverlap(previous.routeTokens, current.routeTokens)
        val sameRoute = originOverlap >= 0.62 && destinationOverlap >= 0.62
        val likelySameRoute = routeOverlap >= 0.70

        return when {
            sameRoute && samePrice -> "movesj_same_route_price"
            sameRoute && samePassenger -> "movesj_same_route_passenger"
            likelySameRoute && samePrice -> "movesj_similar_route_price"
            samePrice && samePassenger && metricsClose -> "movesj_same_price_passenger_metrics"
            samePassenger && metricsClose && likelySameRoute -> "movesj_same_passenger_metrics_route"
            else -> null
        }
    }

    private fun uberDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents ||
            current.kmTotal <= 0 || abs(previous.kmTotal - current.kmTotal) > 0.000001 ||
            current.minutesTotal <= 0 || previous.minutesTotal != current.minutesTotal
        ) return null

        val origin = current.originAddress
        val destination = current.destinationAddress
        if (origin.isBlank() || destination.isBlank()) return null
        val sameOrigin = previous.originAddress == origin
        val sameDestination = previous.destinationAddress == destination
        return when {
            sameOrigin && sameDestination -> "uber_same_route"
            sameOrigin && sameStreetWithOcrNoise(previous.destinationStreet, current.destinationStreet,
                previous.destinationAddress, destination) -> "uber_destination_ocr"
            sameDestination && sameStreetWithOcrNoise(previous.originStreet, current.originStreet,
                previous.originAddress, origin) -> "uber_origin_ocr"
            sameOrigin && truncatedAddress(previous.destinationAddress, destination) -> "uber_partial_destination"
            sameDestination && truncatedAddress(previous.originAddress, origin) -> "uber_partial_origin"
            else -> null
        }
    }

    // Compare only the locality after a known street. Never tolerate a changed house number.
    private fun sameStreetWithOcrNoise(street: String, otherStreet: String, a: String, b: String): Boolean {
        if (street.length < 8 || street != otherStreet) return false
        val x = a.removePrefix(street).trim()
        val y = b.removePrefix(street).trim()
        if (minOf(x.length, y.length) < 8 || abs(x.length - y.length) > 1) return false
        val i = x.commonPrefixWith(y).length
        val skipX = if (x.length >= y.length) 1 else 0
        val skipY = if (y.length >= x.length) 1 else 0
        if (skipX == 1 && x.getOrNull(i)?.isLetter() != true) return false
        if (skipY == 1 && y.getOrNull(i)?.isLetter() != true) return false
        return x.substring(i + skipX) == y.substring(i + skipY)
    }

    private fun truncatedAddress(a: String, b: String): Boolean {
        val shorter = if (a.length < b.length) a else b
        val longer = if (a.length < b.length) b else a
        // Require a complete numbered prefix. Number 42 must never match 420.
        return shorter.length >= 8 && shorter.any { it.isLetter() } &&
            shorter.any { it.isDigit() } && longer.startsWith("$shorter ")
    }

    private fun buildFingerprint(
        offerData: Map<String, Any>,
        acceptedAtElapsed: Long,
    ): AcceptedOfferFingerprint {
        val originAddress = offerData["origin_address"]?.toString().orEmpty()
        val destinationAddress = offerData["destination_address"]?.toString().orEmpty()

        val appKey = normalizeFingerprintValue(resolveOfferAppKey(offerData))
        fun address(text: String): String {
            val normalized = normalizedRouteText(text)
            return if (appKey == "uber") normalized.removePrefix("voce esta offline ") else normalized
        }
        fun street(text: String): String =
            if (appKey == "uber" && ',' in text) address(text.substringBefore(',')) else ""

        return AcceptedOfferFingerprint(
            appKey = appKey,
            lastSeenElapsed = acceptedAtElapsed,
            priceCents = parsePriceCents(offerData["valor_bruto"]?.toString(), roundCents = appKey == "uber"),
            kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0,
            minutesTotal = (offerData["minutos_total"] as? Number)?.toInt() ?: 0,
            passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString()),
            originAddress = address(originAddress),
            destinationAddress = address(destinationAddress),
            originStreet = street(originAddress),
            destinationStreet = street(destinationAddress),
            routeTokens = routeTokens(originAddress) + routeTokens(destinationAddress),
        )
    }

    private fun resolveOfferAppKey(offerData: Map<String, Any>): String? {
        val appValue =
            offerData["platform_name"]?.toString()?.takeIf { it.isNotBlank() }
                ?: offerData["app"]?.toString()?.takeIf { it.isNotBlank() }
                ?: return null

        return when {
            appValue.equals("MoveSj", ignoreCase = true) -> "MoveSj"
            appValue.equals("MeLevaSJ", ignoreCase = true) -> "MeLevaSJ"
            appValue.contains("99", ignoreCase = true) -> "99"
            else -> appValue
        }
    }

    private fun parsePriceCents(value: String?, roundCents: Boolean = false): Int {
        if (value.isNullOrBlank()) {
            return 0
        }

        val clean = value.filter { it.isDigit() || it == ',' || it == '.' }
        if (clean.isBlank()) {
            return 0
        }

        val normalized =
            if (clean.contains(",")) {
                clean.replace(".", "").replace(",", ".")
            } else {
                clean
            }

        val parsed = normalized.toDoubleOrNull() ?: return 0
        return if (roundCents) kotlin.math.round(parsed * 100).toInt() else (parsed * 100).toInt()
    }

    private fun tokenOverlap(
        left: String,
        right: String,
    ): Double {
        return tokenOverlap(routeTokens(left), routeTokens(right))
    }

    private fun tokenOverlap(
        left: Set<String>,
        right: Set<String>,
    ): Double {
        if (left.isEmpty() || right.isEmpty()) {
            return 0.0
        }

        val common = left.intersect(right).size
        if (common < 2) {
            return 0.0
        }

        return common.toDouble() / minOf(left.size, right.size).toDouble()
    }

    private fun routeTokens(value: String): Set<String> {
        val ignored =
            setOf(
                "avenida",
                "brasil",
                "colonia",
                "definir",
                "minas",
                "para",
                "rua",
                "sao",
                "santa",
            )

        return normalizedRouteText(value)
            .split(Regex("\\s+"))
            .map { it.trim() }
            .filter { it.length >= 3 && it !in ignored }
            .toSet()
    }

    private fun hasReliableRouteEndpoint(value: String): Boolean {
        val tokens = routeTokens(value)
        return tokens.size >= 2 || isLikelyNamedPlaceEndpoint(value)
    }

    private fun isLikelyNamedPlaceEndpoint(value: String): Boolean {
        val normalized = normalizedRouteText(value)
        val tokens = routeTokens(value)

        return normalized.length >= 5 &&
            tokens.size == 1 &&
            tokens.firstOrNull().orEmpty().length >= 5 &&
            normalized.any { it.isLetter() }
    }

    private fun normalizedRouteText(value: String?): String {
        if (value.isNullOrBlank()) {
            return ""
        }

        return normalizedText(value)
            .replace(Regex("[^a-z0-9]+"), " ")
            .trim()
    }

    private fun normalizeFingerprintValue(value: String?): String {
        if (value.isNullOrBlank()) {
            return ""
        }

        val normalized =
            Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
                .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")

        return normalized.lowercase().replace(" ", "")
    }

    private fun normalizedText(value: String?): String {
        if (value.isNullOrBlank()) {
            return ""
        }

        val normalized =
            Normalizer.normalize(value, Normalizer.Form.NFD)
                .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")

        return normalized.lowercase()
    }

    private data class AcceptedOfferFingerprint(
        val appKey: String,
        var lastSeenElapsed: Long,
        val priceCents: Int,
        val kmTotal: Double,
        val minutesTotal: Int,
        val passengerName: String,
        val originAddress: String,
        val destinationAddress: String,
        val originStreet: String,
        val destinationStreet: String,
        val routeTokens: Set<String>,
    )
}
