package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

internal sealed class OfferResolution {
    data object New : OfferResolution()
    data class Duplicate(val existingOfferId: String?, val reason: String) : OfferResolution()
    data class Enrich(
        val existingOfferId: String,
        val reason: String,
        val mergedOfferData: Map<String, Any>,
    ) : OfferResolution()
}

/**
 * Independent per-(source, platform) deduplicator and card-session tracker resilient to
 * OCR variations, missing-number truncation, partial 99 reads, and platform reclassification.
 * Never merges distinct prices, streets, house numbers, or live vs. simulation sources.
 */
internal class RideOfferDuplicateGuard(
    private val duplicateWindowMs: Long,
    private val maxPerPartition: Int = 12,
    private val disappearMissThreshold: Int = 3,
    private val disappearGraceMs: Long = 2_500L,
    private val activeEnrichmentWindowMs: Long = 6_000L,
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
    fun resolveOffer(
        offerData: Map<String, Any>,
        nowElapsed: Long,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
        originatingPlatformHint: String? = null,
    ): OfferResolution {
        val current = buildFingerprint(offerData, nowElapsed, source)
        val partitionKey = "${source.code}:${current.appKey}"
        val list = partitions[partitionKey]
        if (list != null) {
            prunePartition(list, nowElapsed)
            for (previous in list.asReversed()) {
                val reason = duplicateReason(previous, current, nowElapsed) ?: continue
                if (current.appKey == "uber" || current.appKey == "99") {
                    previous.lastSeenElapsed = nowElapsed
                    previous.consecutiveMisses = 0
                }
                val existingId = previous.localOfferId
                if (existingId != null && (current.appKey == "uber" || current.appKey == "99")) {
                    val merged = mergeForEnrichment(previous, current)
                    if (merged != null) {
                        previous.applyMerged(merged, nowElapsed)
                        return OfferResolution.Enrich(existingId, reason, merged)
                    }
                }
                return OfferResolution.Duplicate(existingId, reason)
            }
        }

        // Guard against floating 99 bubble / occluded UberX reclassifying an already active card.
        if (source == OfferCaptureSource.LIVE && originatingPlatformHint != null) {
            val hintKey = normalizeFingerprintValue(OfferIdentity.canonicalPlatform(originatingPlatformHint))
            if (hintKey != current.appKey && isUberOr99(hintKey) && isUberOr99(current.appKey)) {
                val otherKey = "${source.code}:$hintKey"
                val otherList = partitions[otherKey]
                if (otherList != null) {
                    prunePartition(otherList, nowElapsed)
                    for (previous in otherList.asReversed()) {
                        if (nowElapsed - previous.lastSeenElapsed > activeEnrichmentWindowMs) continue
                        if (isCrossPlatformSameCard(previous, current)) {
                            previous.lastSeenElapsed = nowElapsed
                            previous.consecutiveMisses = 0
                            return OfferResolution.Duplicate(
                                previous.localOfferId,
                                "cross_platform_reclassified_duplicate",
                            )
                        }
                    }
                }
            }
        }

        return OfferResolution.New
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
            val reason = duplicateReason(previous, current, nowElapsed) ?: continue
            // Keep the original route as reference while the same card remains visible.
            if (current.appKey == "uber" || current.appKey == "99") {
                previous.lastSeenElapsed = nowElapsed
                previous.consecutiveMisses = 0
            }
            return reason
        }
        return null
    }

    /**
     * Hysteresis hook for live screens: closes the active card session only after
     * consecutive non-offer reads AND a grace period, so transient OCR glitches keep
     * deduplication active while a dismissed/replaced ride unlocks quickly.
     */
    @Synchronized
    fun onNoOfferFrame(
        platform: String,
        nowElapsed: Long,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
    ) {
        if (source != OfferCaptureSource.LIVE) return
        val appKey = normalizeFingerprintValue(OfferIdentity.canonicalPlatform(platform))
        if (!isUberOr99(appKey)) return
        val list = partitions["${source.code}:$appKey"] ?: return
        prunePartition(list, nowElapsed)
        list.removeAll { fp ->
            fp.consecutiveMisses++
            fp.consecutiveMisses >= disappearMissThreshold &&
                (nowElapsed - fp.lastSeenElapsed) >= disappearGraceMs
        }
    }

    /** Immediately releases active session state when the platform explicitly displays expiration. */
    @Synchronized
    fun expireActiveSession(
        platform: String,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
    ) {
        val appKey = normalizeFingerprintValue(OfferIdentity.canonicalPlatform(platform))
        partitions.remove("${source.code}:$appKey")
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

    private fun isUberOr99(appKey: String): Boolean = appKey == "uber" || appKey == "99"

    private fun duplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
        nowElapsed: Long,
    ): String? {
        if (previous.source != current.source || previous.appKey != current.appKey) return null

        // If both carry an external offer ID, let ID decide definitively.
        if (previous.externalOfferId.isNotBlank() && current.externalOfferId.isNotBlank()) {
            return if (previous.externalOfferId == current.externalOfferId) {
                "${current.appKey}_external_id"
            } else {
                null
            }
        }

        val isRecentlySeen = (nowElapsed - previous.lastSeenElapsed) <= activeEnrichmentWindowMs
        return when (current.appKey) {
            "uber" -> uberDuplicateReason(previous, current, isRecentlySeen)
            "99" -> ninetyNineDuplicateReason(previous, current, isRecentlySeen)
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
        val originOverlap = tokenOverlap(previous.originParsed.normalized, current.originParsed.normalized)
        val destinationOverlap = tokenOverlap(previous.destinationParsed.normalized, current.destinationParsed.normalized)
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
        isRecentlySeen: Boolean,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null

        val originExact = previous.originParsed.normalized.isNotEmpty() &&
            previous.originParsed.normalized == current.originParsed.normalized
        val destExact = previous.destinationParsed.normalized.isNotEmpty() &&
            previous.destinationParsed.normalized == current.destinationParsed.normalized
        val sameOrigin = AddressMatcher.matches(previous.originParsed, current.originParsed)
        val sameDestination = AddressMatcher.matches(previous.destinationParsed, current.destinationParsed)

        val kmDiff = abs(previous.kmTotal - current.kmTotal)
        val minDiff = abs(previous.minutesTotal - current.minutesTotal)
        val exactMetrics = current.kmTotal > 0.0 && current.minutesTotal > 0 &&
            kmDiff <= 0.000001 && minDiff == 0
        val closeLiveMetrics = previous.kmTotal > 0.0 && current.kmTotal > 0.0 &&
            previous.minutesTotal > 0 && current.minutesTotal > 0 &&
            kmDiff <= 0.30 && minDiff <= 1

        if (sameOrigin && sameDestination && (exactMetrics || closeLiveMetrics)) {
            return when {
                originExact && destExact && exactMetrics -> "uber_same_route"
                originExact && destExact -> "uber_same_route_eta_shift"
                else -> "uber_same_route_ocr_variant"
            }
        }

        // Allow partial enrichment when a single frame drops one endpoint while card stays visible.
        if (isRecentlySeen && exactMetrics && (sameOrigin || sameDestination)) {
            val missingEndpoint = previous.originParsed.normalized.isEmpty() ||
                current.originParsed.normalized.isEmpty() ||
                previous.destinationParsed.normalized.isEmpty() ||
                current.destinationParsed.normalized.isEmpty()
            if (missingEndpoint) return "uber_partial_missing_endpoint"
        }

        return null
    }

    private fun ninetyNineDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
        isRecentlySeen: Boolean,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null

        val sameOrigin = AddressMatcher.matches(previous.originParsed, current.originParsed)
        val sameDest = AddressMatcher.matches(previous.destinationParsed, current.destinationParsed)
        val prevBlank = previous.originParsed.normalized.isEmpty() && previous.destinationParsed.normalized.isEmpty()
        val currBlank = current.originParsed.normalized.isEmpty() && current.destinationParsed.normalized.isEmpty()

        val kmDiff = abs(previous.kmTotal - current.kmTotal)
        val minDiff = abs(previous.minutesTotal - current.minutesTotal)
        val closeMetrics = current.kmTotal > 0.0 && current.minutesTotal > 0 &&
            kmDiff <= 0.30 && minDiff <= 1

        if (prevBlank && currBlank) {
            return if (current.kmTotal > 0.0 && kmDiff <= 0.01 && minDiff == 0) {
                "99_same_metrics_no_address"
            } else {
                null
            }
        }

        if (sameOrigin && sameDest && closeMetrics) {
            return "99_same_route"
        }

        // Handle 99 partial reads (0-1 stats or Google Routes estimate followed by full 2-stat OCR).
        if (isRecentlySeen && (!previous.hasCompleteStats || !current.hasCompleteStats)) {
            if ((sameOrigin && sameDest) ||
                ((sameOrigin || sameDest) && hasAnyBlankEndpoint(previous, current))
            ) {
                return "99_stats_refinement"
            }
        }

        if (isRecentlySeen && closeMetrics && (sameOrigin || sameDest) && hasAnyBlankEndpoint(previous, current)) {
            return "99_partial_missing_endpoint"
        }

        return null
    }

    private fun isCrossPlatformSameCard(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): Boolean {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return false
        val kmDiff = abs(previous.kmTotal - current.kmTotal)
        val minDiff = abs(previous.minutesTotal - current.minutesTotal)
        if (previous.kmTotal <= 0.0 || current.kmTotal <= 0.0 || kmDiff > 0.30 || minDiff > 1) return false
        return AddressMatcher.matches(previous.originParsed, current.originParsed) &&
            AddressMatcher.matches(previous.destinationParsed, current.destinationParsed)
    }

    private fun hasAnyBlankEndpoint(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): Boolean = previous.originParsed.normalized.isEmpty() ||
        current.originParsed.normalized.isEmpty() ||
        previous.destinationParsed.normalized.isEmpty() ||
        current.destinationParsed.normalized.isEmpty()

    private fun mergeForEnrichment(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): Map<String, Any>? {
        val isUber = current.appKey == "uber"
        val base = previous.rawOfferData.toMutableMap()
        var changed = false

        val currOrigin = current.rawOfferData["origin_address"]?.toString().orEmpty()
        val prevOrigin = base["origin_address"]?.toString().orEmpty()
        if (AddressMatcher.isBetterAddress(currOrigin, prevOrigin, isUber)) {
            base["origin_address"] = currOrigin
            changed = true
        }

        val currDest = current.rawOfferData["destination_address"]?.toString().orEmpty()
        val prevDest = base["destination_address"]?.toString().orEmpty()
        if (AddressMatcher.isBetterAddress(currDest, prevDest, isUber)) {
            base["destination_address"] = currDest
            changed = true
        }

        if (!previous.hasCompleteStats && current.hasCompleteStats &&
            current.kmTotal > 0.0 && current.minutesTotal > 0
        ) {
            base["km_total"] = current.kmTotal
            base["minutos_total"] = current.minutesTotal
            base["route_enriched"] = false
            base["stats_incomplete"] = false
            current.rawOfferData["ganho_km"]?.let { base["ganho_km"] = it }
            changed = true
        }

        for (key in listOf("avaliacao", "passenger_name", "perfil_passageiro", "forma_pagamento", "tipo_corrida")) {
            val prevVal = base[key]?.toString().orEmpty().trim()
            val currVal = current.rawOfferData[key]?.toString().orEmpty().trim()
            if (prevVal.isEmpty() && currVal.isNotEmpty()) {
                base[key] = currVal
                changed = true
            }
        }

        return if (changed) {
            previous.localOfferId?.let { base["local_offer_id"] = it }
            base
        } else {
            null
        }
    }

    private fun meLevaDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null
        if (previous.originParsed.normalized.isEmpty() || previous.destinationParsed.normalized.isEmpty() ||
            current.originParsed.normalized.isEmpty() || current.destinationParsed.normalized.isEmpty()
        ) return null
        val sameOrigin = AddressMatcher.matches(previous.originParsed, current.originParsed) ||
            tokenOverlap(previous.originParsed.normalized, current.originParsed.normalized) >= 0.70
        val sameDest = AddressMatcher.matches(previous.destinationParsed, current.destinationParsed) ||
            tokenOverlap(previous.destinationParsed.normalized, current.destinationParsed.normalized) >= 0.70
        return if (sameOrigin && sameDest) "melevasj_same_route_price" else null
    }

    private fun genericDuplicateReason(
        previous: AcceptedOfferFingerprint,
        current: AcceptedOfferFingerprint,
    ): String? {
        if (current.priceCents <= 0 || previous.priceCents != current.priceCents) return null
        val sameMetrics = abs(previous.kmTotal - current.kmTotal) <= 0.05 &&
            previous.minutesTotal == current.minutesTotal
        val sameRoute = previous.originParsed.normalized.isNotEmpty() &&
            previous.originParsed.normalized == current.originParsed.normalized &&
            previous.destinationParsed.normalized == current.destinationParsed.normalized
        return if (sameMetrics && sameRoute) "generic_same_offer" else null
    }

    private fun buildFingerprint(
        offerData: Map<String, Any>,
        acceptedAtElapsed: Long,
        source: OfferCaptureSource,
    ): AcceptedOfferFingerprint {
        val originAddress = offerData["origin_address"]?.toString().orEmpty()
        val destinationAddress = offerData["destination_address"]?.toString().orEmpty()
        val appKey = normalizeFingerprintValue(
            OfferIdentity.canonicalPlatform(
                offerData["platform_name"]?.toString()?.takeIf { it.isNotBlank() }
                    ?: offerData["app"]?.toString(),
            ),
        )
        val isUber = appKey == "uber"
        val originParsed = AddressMatcher.parse(originAddress, isUber)
        val destinationParsed = AddressMatcher.parse(destinationAddress, isUber)

        val priceCents = (offerData["gross_value_cents"] as? Number)?.toInt()
            ?: OfferPriceParser.toCents(offerData["valor_bruto"]?.toString())
        val rawMinutes = offerData["minutos_total"]
        val minutes = when (rawMinutes) {
            is Number -> rawMinutes.toInt()
            is String -> rawMinutes.replace('l', '1').replace('I', '1').replace('L', '1').trim().toIntOrNull() ?: 0
            else -> 0
        }
        val kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val isRouteEnriched = offerData["route_enriched"] == true
        val isStatsIncomplete = offerData["stats_incomplete"] == true
        val hasCompleteStats = !isRouteEnriched && !isStatsIncomplete && kmTotal > 0.0 && minutes > 0

        return AcceptedOfferFingerprint(
            source = source,
            appKey = appKey,
            localOfferId = offerData["local_offer_id"]?.toString()?.takeIf { it.isNotBlank() },
            lastSeenElapsed = acceptedAtElapsed,
            priceCents = priceCents,
            kmTotal = kmTotal,
            minutesTotal = minutes,
            passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString()),
            originParsed = originParsed,
            destinationParsed = destinationParsed,
            routeTokens = routeTokens(originAddress) + routeTokens(destinationAddress),
            externalOfferId = (offerData["external_offer_id"] ?: offerData["offer_id"])
                ?.toString()?.trim().orEmpty(),
            hasCompleteStats = hasCompleteStats,
            rawOfferData = offerData.toMap(),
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
        val localOfferId: String?,
        var lastSeenElapsed: Long,
        var priceCents: Int,
        var kmTotal: Double,
        var minutesTotal: Int,
        var passengerName: String,
        var originParsed: AddressMatcher.ParsedAddress,
        var destinationParsed: AddressMatcher.ParsedAddress,
        var routeTokens: Set<String>,
        val externalOfferId: String,
        var hasCompleteStats: Boolean,
        var rawOfferData: Map<String, Any>,
        var consecutiveMisses: Int = 0,
    ) {
        fun applyMerged(merged: Map<String, Any>, nowElapsed: Long) {
            val isUber = appKey == "uber"
            val origin = merged["origin_address"]?.toString().orEmpty()
            val destination = merged["destination_address"]?.toString().orEmpty()
            originParsed = AddressMatcher.parse(origin, isUber)
            destinationParsed = AddressMatcher.parse(destination, isUber)
            kmTotal = (merged["km_total"] as? Number)?.toDouble() ?: kmTotal
            minutesTotal = (merged["minutos_total"] as? Number)?.toInt() ?: minutesTotal
            hasCompleteStats = merged["route_enriched"] != true &&
                merged["stats_incomplete"] != true &&
                kmTotal > 0.0 && minutesTotal > 0
            rawOfferData = merged.toMap()
            lastSeenElapsed = nowElapsed
            consecutiveMisses = 0
        }
    }
}
