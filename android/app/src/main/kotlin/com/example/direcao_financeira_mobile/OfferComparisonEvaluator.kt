package com.example.direcao_financeira_mobile

import kotlin.math.abs

data class OfferEvaluationConfig(
    val indicators: Map<String, Boolean>,
    val gainPerKmBad: Double,
    val gainPerKmGood: Double,
    val gainPerHourBad: Double,
    val gainPerHourGood: Double,
    val passengerRatingBad: Double,
    val passengerRatingGood: Double,
    val fuelPricePerLiterCents: Int,
    val kmPerLiter: Double,
    val displayDurationMs: Long,
) {
    companion object {
        fun fromSettings() = OfferEvaluationConfig(
            indicators = SettingsManager.indicators,
            gainPerKmBad = SettingsManager.gainPerKmBad,
            gainPerKmGood = SettingsManager.gainPerKmGood,
            gainPerHourBad = SettingsManager.gainPerHourBad,
            gainPerHourGood = SettingsManager.gainPerHourGood,
            passengerRatingBad = SettingsManager.passengerRatingBad,
            passengerRatingGood = SettingsManager.passengerRatingGood,
            fuelPricePerLiterCents = SettingsManager.fuelPricePerLiterCents,
            kmPerLiter = SettingsManager.kmPerLiter,
            displayDurationMs = (SettingsManager.duration.coerceAtLeast(3) * 1000L),
        )
    }
}

enum class OfferOverlayMode { HIDDEN, SINGLE, MULTI }

enum class EvaluatedSignal(val label: String) {
    GOOD("bom"),
    MEDIUM("medio"),
    BAD("ruim"),
}

data class EvaluatedOffer(
    val localOfferId: String,
    val platform: String,
    val source: OfferCaptureSource,
    val grossValueCents: Int,
    val grossValueText: String,
    val totalKm: Double,
    val totalMinutes: Int,
    val rating: Double?,
    val gainPerKm: Double,
    val gainPerHour: Double,
    val profitValue: Double,
    val profitPerHour: Double,
    val signal: EvaluatedSignal,
    val comparable: Boolean,
    val score: Double?,
    val detectedAtElapsedMs: Long,
    val expiresAtElapsedMs: Long,
    val rawOfferData: Map<String, Any>,
)

data class OfferComparisonSnapshot(
    val mode: OfferOverlayMode,
    val visible: List<EvaluatedOffer>,
    val extraCount: Int,
    val totalActive: Int,
    val bestOfferId: String?,
)

/**
 * Pure JVM evaluator holding active visual offer cards with independent expiration timers.
 * Never touches financial records or persisted rides when cards expire visually.
 */
class OfferComparisonEvaluator(
    private var config: OfferEvaluationConfig,
    private val maxVisible: Int = 3,
    private val maxStored: Int = 12,
) {
    private val entries = linkedMapOf<String, EvaluatedOffer>()

    @Synchronized
    fun updateConfig(newConfig: OfferEvaluationConfig) {
        config = newConfig
    }

    @Synchronized
    fun addOrUpdate(data: Map<String, Any>, nowElapsedMs: Long): OfferComparisonSnapshot {
        pruneExpiredLocked(nowElapsedMs)
        val platform = OfferIdentity.canonicalPlatform(
            data["platform_name"]?.toString()?.takeIf { it.isNotBlank() } ?: data["app"]?.toString(),
        )
        val sourceCode = data["capture_source"]?.toString()
        val source = OfferCaptureSource.entries.firstOrNull { it.code == sourceCode }
            ?: if (data["from_photos"] == true) OfferCaptureSource.GOOGLE_PHOTOS else OfferCaptureSource.LIVE
        val localId = data["local_offer_id"]?.toString()?.takeIf { it.isNotBlank() }
            ?: "${source.code}-${platform.lowercase()}-${data["valor_bruto"]}-${data["km_total"]}-${data["minutos_total"]}-${data["origin_address"]?.toString().orEmpty().take(24)}"

        // Preserve original expiration when updating an already displayed card.
        val existing = entries[localId]
        val detectedAt = existing?.detectedAtElapsedMs ?: nowElapsedMs
        val expiresAt = existing?.expiresAtElapsedMs ?: (nowElapsedMs + config.displayDurationMs)

        entries[localId] = evaluate(localId, platform, source, data, detectedAt, expiresAt)

        while (entries.size > maxStored) {
            val oldest = entries.values.minByOrNull { it.detectedAtElapsedMs } ?: break
            entries.remove(oldest.localOfferId)
        }
        return buildSnapshotLocked(nowElapsedMs)
    }

    @Synchronized
    fun removeById(localOfferId: String) {
        entries.remove(localOfferId)
    }

    @Synchronized
    fun removeByMatch(
        platform: String,
        grossValueCents: Int,
        origin: String?,
        destination: String?,
        source: OfferCaptureSource? = null,
    ) {
        val canonical = OfferIdentity.canonicalPlatform(platform)
        val targetOrigin = origin?.trim()?.lowercase().orEmpty()
        val targetDest = destination?.trim()?.lowercase().orEmpty()
        val candidate = entries.values.firstOrNull { entry ->
            entry.platform == canonical &&
                (source == null || entry.source == source) &&
                entry.grossValueCents == grossValueCents &&
                (targetOrigin.isBlank() || entry.rawOfferData["origin_address"]?.toString()?.trim()?.lowercase() == targetOrigin) &&
                (targetDest.isBlank() || entry.rawOfferData["destination_address"]?.toString()?.trim()?.lowercase() == targetDest)
        }
        if (candidate != null) {
            entries.remove(candidate.localOfferId)
        }
    }

    @Synchronized
    fun snapshot(nowElapsedMs: Long): OfferComparisonSnapshot {
        pruneExpiredLocked(nowElapsedMs)
        return buildSnapshotLocked(nowElapsedMs)
    }

    @Synchronized
    fun nextExpirationDelayMs(nowElapsedMs: Long): Long? {
        pruneExpiredLocked(nowElapsedMs)
        val next = entries.values.minOfOrNull { it.expiresAtElapsedMs } ?: return null
        return (next - nowElapsedMs).coerceAtLeast(50L)
    }

    @Synchronized
    fun clear() {
        entries.clear()
    }

    private fun pruneExpiredLocked(nowElapsedMs: Long) {
        entries.entries.removeAll { (_, offer) -> nowElapsedMs >= offer.expiresAtElapsedMs }
    }

    private fun buildSnapshotLocked(nowElapsedMs: Long): OfferComparisonSnapshot {
        val active = entries.values
            .map { offer ->
                evaluate(
                    offer.localOfferId,
                    offer.platform,
                    offer.source,
                    offer.rawOfferData,
                    offer.detectedAtElapsedMs,
                    offer.expiresAtElapsedMs,
                )
            }
        val mode = when {
            active.isEmpty() -> OfferOverlayMode.HIDDEN
            active.size == 1 -> OfferOverlayMode.SINGLE
            else -> OfferOverlayMode.MULTI
        }

        val allComparable = active.size >= 2 && active.all { it.comparable }
        val ranked = if (allComparable) {
            active.sortedWith(
                compareByDescending<EvaluatedOffer> { it.score ?: Double.NEGATIVE_INFINITY }
                    .thenByDescending { it.detectedAtElapsedMs },
            )
        } else {
            active.sortedByDescending { it.detectedAtElapsedMs }
        }

        val bestId = if (allComparable) {
            val top = ranked.first()
            val second = ranked.getOrNull(1)
            val topScore = top.score
            val secondScore = second?.score
            if (topScore != null && secondScore != null && abs(topScore - secondScore) > 0.0001) {
                top.localOfferId
            } else {
                null
            }
        } else {
            null
        }

        val visible = ranked.take(maxVisible)
        return OfferComparisonSnapshot(
            mode = mode,
            visible = visible,
            extraCount = (ranked.size - visible.size).coerceAtLeast(0),
            totalActive = ranked.size,
            bestOfferId = bestId,
        )
    }

    private fun evaluate(
        localId: String,
        platform: String,
        source: OfferCaptureSource,
        data: Map<String, Any>,
        detectedAt: Long,
        expiresAt: Long,
    ): EvaluatedOffer {
        val grossCents = (data["gross_value_cents"] as? Number)?.toInt()
            ?: OfferPriceParser.toCents(data["valor_bruto"]?.toString())
        val grossValue = grossCents / 100.0
        val totalKm = (data["km_total"] as? Number)?.toDouble() ?: 0.0
        val totalMinutes = (data["minutos_total"] as? Number)?.toInt() ?: 0
        val displayedGainPerKm = (data["ganho_km"] as? Number)?.toDouble()
        val fuelCost = if (totalKm > 0 && config.kmPerLiter > 0 && config.fuelPricePerLiterCents > 0) {
            (totalKm / config.kmPerLiter) * (config.fuelPricePerLiterCents / 100.0)
        } else {
            0.0
        }
        val rating = data["avaliacao"]?.toString()
            ?.replace("\u2605", "")
            ?.replace("\u2B50", "")
            ?.replace(',', '.')
            ?.trim()
            ?.toDoubleOrNull()
            ?.takeIf { it in 0.0..5.0 }

        val gainPerKm = displayedGainPerKm ?: if (totalKm > 0) grossValue / totalKm else 0.0
        val gainPerHour = if (totalMinutes > 0) (grossValue / totalMinutes) * 60.0 else 0.0
        val profitValue = grossValue - fuelCost
        val profitPerHour = if (totalMinutes > 0) (profitValue / totalMinutes) * 60.0 else 0.0
        val signal = evaluateSignal(gainPerKm, gainPerHour, rating ?: 5.0)
        val comparable = grossCents > 0 && totalKm > 0.0 && totalMinutes > 0
        val score = if (comparable) computeScore(gainPerKm, gainPerHour, profitPerHour, rating) else null
        val valueText = data["valor_bruto"]?.toString()?.takeIf { it.isNotBlank() }
            ?: String.format(java.util.Locale.forLanguageTag("pt-BR"), "R$ %.2f", grossValue)

        return EvaluatedOffer(
            localOfferId = localId,
            platform = platform,
            source = source,
            grossValueCents = grossCents,
            grossValueText = valueText,
            totalKm = totalKm,
            totalMinutes = totalMinutes,
            rating = rating,
            gainPerKm = gainPerKm,
            gainPerHour = gainPerHour,
            profitValue = profitValue,
            profitPerHour = profitPerHour,
            signal = signal,
            comparable = comparable,
            score = score,
            detectedAtElapsedMs = detectedAt,
            expiresAtElapsedMs = expiresAt,
            rawOfferData = data,
        )
    }

    private fun computeScore(
        gainPerKm: Double,
        gainPerHour: Double,
        profitPerHour: Double,
        rating: Double?,
    ): Double {
        var total = 0.0
        var weight = 0.0
        if (config.indicators["R$/Km"] == true && config.gainPerKmGood > 0) {
            total += (gainPerKm / config.gainPerKmGood) * 0.40
            weight += 0.40
        }
        if (config.indicators["R$/Hora"] == true && config.gainPerHourGood > 0) {
            total += (gainPerHour / config.gainPerHourGood) * 0.30
            weight += 0.30
        }
        if (config.indicators["Lucro/H"] == true && config.gainPerHourGood > 0) {
            total += (profitPerHour / config.gainPerHourGood) * 0.25
            weight += 0.25
        }
        if (config.indicators["Nota"] == true && rating != null) {
            total += (rating / 5.0) * 0.05
            weight += 0.05
        }
        if (weight <= 0.0) {
            return (gainPerKm * 0.5) + ((gainPerHour / 20.0) * 0.5)
        }
        return total / weight
    }

    private fun evaluateSignal(gainPerKm: Double, gainPerHour: Double, rating: Double): EvaluatedSignal {
        val statuses = mutableListOf<EvaluatedSignal>()
        if (config.indicators["R$/Km"] == true) {
            statuses.add(threshold(gainPerKm, config.gainPerKmBad, config.gainPerKmGood))
        }
        if (config.indicators["R$/Hora"] == true || config.indicators["Lucro/H"] == true) {
            statuses.add(threshold(gainPerHour, config.gainPerHourBad, config.gainPerHourGood))
        }
        if (config.indicators["Nota"] == true) {
            statuses.add(threshold(rating, config.passengerRatingBad, config.passengerRatingGood))
        }
        return when {
            statuses.isEmpty() -> EvaluatedSignal.GOOD
            statuses.any { it == EvaluatedSignal.BAD } -> EvaluatedSignal.BAD
            statuses.any { it == EvaluatedSignal.MEDIUM } -> EvaluatedSignal.MEDIUM
            else -> EvaluatedSignal.GOOD
        }
    }

    private fun threshold(value: Double, bad: Double, good: Double): EvaluatedSignal = when {
        value < bad -> EvaluatedSignal.BAD
        value >= good -> EvaluatedSignal.GOOD
        else -> EvaluatedSignal.MEDIUM
    }
}
