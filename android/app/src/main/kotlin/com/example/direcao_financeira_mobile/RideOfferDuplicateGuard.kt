package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

/**
 * Independent per-(source, platform) deduplicator resilient to small OCR variations.
 * Never deduplicates offers across distinct platforms or between live and simulation sources.
 */
internal class RideOfferDuplicateGuard(
    private val duplicateWindowMs: Long,
    private val maxPerPartition: Int = 12,
) {
    private val partitions = mutableMapOf<String, MutableList<AcceptedOfferFingerprint>>()

    @Synchronized
    fun rememberAcceptedOffer(
        offerData: Map<String, Any>,
        acceptedAtElapsed: Long,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
    ) {
        val fp = buildFingerprint(offerData, acceptedAtElapsed, source)
        val partitionKey = "${source.code}:${fp.appKey}"
        val list = partitions.getOrPut(partitionKey) { mutableListOf() }
        prunePartition(list, acceptedAtElapsed)
        list.add(fp)
        while (list.size > maxPerPartition) {
            list.removeAt(0)
        }
    }

    @Synchronized
    fun recentDuplicateReason(
        offerData: Map<String, Any>,
        nowElapsed: Long,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
    ): String? {
        val current = buildFingerprint(offerData, nowElapsed, source)
        val partitionKey = "${source.code}:${current.appKey}"
        val list = partitions[partitionKey] ?: return null
        prunePartition(list, nowElapsed)

        for (previous in list.asReversed()) {
            val reason = duplicateReason(previous, current) ?: continue
            // Keep the original route as reference while the same card remains visible.
            if (current.appKey == "uber" || current.appKey == "99") {
                previous.lastSeenElapsed = nowElapsed
            }
            return reason
        }
        return null
    }

    @Synchronized
    fun clearSource(source: OfferCaptureSource) {
        partitions.keys.removeAll { it.startsWith("${source.code}:") }
    }

    @Synchronized
    fun clear() {
        partitions.clear()
    }

    fun hasReliableMoveSjOfferData(offerData: Map<String, Any>): Boolean {
        val priceCents = OfferPriceParser.toCents(offerData["valor_bruto"]?.toString())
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

    private fun prunePartition(list: MutableList<AcceptedOfferFingerprint>, nowElapsed: Long) {
        list.removeAll { nowElapsed - it.lastSeenElapsed > duplicateWindowMs }
    }

    private fun duplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (previous.source != current.source || previous.appKey != current.appKey) return null

        // If both carries an external offer ID, let ID decide definitively.
        if (previous.externalOfferId.isNotBlank() && current.externalOfferId.isNotBlank()) {
            return if (previous.externalOfferId == current.externalOfferId) {
                "${current.appKey}_external_id"
            } else {
                null
            }
        }

        return when (current.appKey) {
            "uber" -> uberDuplicateReason(previous, current)
            "99" -> ninetyNineDuplicateReason(previous, current)
            "movesj" -> moveSjDuplicateReason(previous, current)
            "melevasj" -> meLevaDuplicateReason(previous, current)
            else -> genericDuplicateReason(previous, current)
        }
    }

    private fun moveSjDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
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
            sameOrigin && sameStreetWithOcrNoise(
                previous.destinationStreet, current.destinationStreet,
                previous.destinationAddress, destination,
            ) -> "uber_destination_ocr"
            sameDestination && sameStreetWithOcrNoise(
                previous.originStreet, current.originStreet,
                previous.originAddress, origin,
            ) -> "uber_origin_ocr"
            sameOrigin && truncatedAddress(previous.destinationAddress, destination) -> "uber_partial_destination"
            sameDestination && truncatedAddress(previous.originAddress, origin) -> "uber_partial_origin"
            else -> null
        }
    }

    private fun ninetyNineDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents ||
            current.kmTotal <= 0 || abs(previous.kmTotal - current.kmTotal) > 0.05 ||
            current.minutesTotal <= 0 || abs(previous.minutesTotal - current.minutesTotal) > 1
        ) return null

        val origin = current.originAddress
        val destination = current.destinationAddress
        if (origin.isBlank() || destination.isBlank()) {
            return if (previous.originAddress.isBlank() && previous.destinationAddress.isBlank() &&
                abs(previous.kmTotal - current.kmTotal) <= 0.01 &&
                previous.minutesTotal == current.minutesTotal
            ) "99_same_metrics_no_address" else null
        }
        val sameOrigin = previous.originAddress == origin ||
            sameStreetWithOcrNoise(previous.originStreet, current.originStreet, previous.originAddress, origin) ||
            truncatedAddress(previous.originAddress, origin)
        val sameDest = previous.destinationAddress == destination ||
            sameStreetWithOcrNoise(previous.destinationStreet, current.destinationStreet, previous.destinationAddress, destination) ||
            truncatedAddress(previous.destinationAddress, destination)
        return if (sameOrigin && sameDest) "99_same_route" else null
    }

    private fun meLevaDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null
        val origin = current.originAddress
        val destination = current.destinationAddress
        if (origin.isBlank() || destination.isBlank()) return null
        val sameOrigin = previous.originAddress == origin ||
            tokenOverlap(previous.originAddress, origin) >= 0.70 ||
            truncatedAddress(previous.originAddress, origin)
        val sameDest = previous.destinationAddress == destination ||
            tokenOverlap(previous.destinationAddress, destination) >= 0.70 ||
            truncatedAddress(previous.destinationAddress, destination)
        return if (sameOrigin && sameDest) "melevasj_same_route_price" else null
    }

    private fun genericDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null
        val sameMetrics = abs(previous.kmTotal - current.kmTotal) <= 0.05 &&
            previous.minutesTotal == current.minutesTotal
        val sameRoute = previous.originAddress.isNotBlank() &&
            previous.originAddress == current.originAddress &&
            previous.destinationAddress == current.destinationAddress
        return if (sameMetrics && sameRoute) "generic_same_offer" else null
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
        source: OfferCaptureSource,
    ): AcceptedOfferFingerprint {
        val originAddress = offerData["origin_address"]?.toString().orEmpty()
        val destinationAddress = offerData["destination_address"]?.toString().orEmpty()
        val appKey = normalizeFingerprintValue(OfferIdentity.canonicalPlatform(
            offerData["platform_name"]?.toString()?.takeIf { it.isNotBlank() }
                ?: offerData["app"]?.toString(),
        ))

        fun address(text: String): String {
            val normalized = normalizedRouteText(text)
            return if (appKey == "uber") normalized.removePrefix("voce esta offline ") else normalized
        }
        fun street(text: String): String = when {
            (appKey == "uber" || appKey == "99") && ',' in text -> address(text.substringBefore(','))
            else -> ""
        }

        val priceCents = (offerData["gross_value_cents"] as? Number)?.toInt()
            ?: OfferPriceParser.toCents(offerData["valor_bruto"]?.toString())
        val rawMinutes = offerData["minutos_total"]
        val minutes = when (rawMinutes) {
            is Number -> rawMinutes.toInt()
            is String -> rawMinutes.replace('l', '1').replace('I', '1').replace('L', '1').trim().toIntOrNull() ?: 0
            else -> 0
        }

        return AcceptedOfferFingerprint(
            source = source,
            appKey = appKey,
            lastSeenElapsed = acceptedAtElapsed,
            priceCents = priceCents,
            kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0,
            minutesTotal = minutes,
            passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString()),
            originAddress = address(originAddress),
            destinationAddress = address(destinationAddress),
            originStreet = street(originAddress),
            destinationStreet = street(destinationAddress),
            routeTokens = routeTokens(originAddress) + routeTokens(destinationAddress),
            externalOfferId = (offerData["external_offer_id"] ?: offerData["offer_id"])
                ?.toString()?.trim().orEmpty(),
        )
    }

    private fun tokenOverlap(left: String, right: String): Double =
        tokenOverlap(routeTokens(left), routeTokens(right))

    private fun tokenOverlap(left: Set<String>, right: Set<String>): Double {
        if (left.isEmpty() || right.isEmpty()) return 0.0
        val common = left.intersect(right).size
        if (common < 2) return 0.0
        return common.toDouble() / minOf(left.size, right.size).toDouble()
    }

    private fun routeTokens(value: String): Set<String> {
        val ignored = setOf(
            "avenida", "brasil", "colonia", "definir", "minas", "para", "rua", "sao", "santa",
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
        if (value.isNullOrBlank()) return ""
        return normalizedText(value).replace(Regex("[^a-z0-9]+"), " ").trim()
    }

    private fun normalizeFingerprintValue(value: String?): String {
        if (value.isNullOrBlank()) return ""
        return Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
            .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")
            .lowercase()
            .replace(" ", "")
    }

    private fun normalizedText(value: String?): String {
        if (value.isNullOrBlank()) return ""
        return Normalizer.normalize(value, Normalizer.Form.NFD)
            .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")
            .lowercase()
    }

    private data class AcceptedOfferFingerprint(
        val source: OfferCaptureSource,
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
        val externalOfferId: String,
    )
}
