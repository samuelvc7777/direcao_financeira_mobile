package com.example.direcao_financeira_mobile

import kotlin.math.abs

/** Optional metadata for a recognized offer. Never infer legs from totals alone. */
internal object OfferLegs {
    private val stats = Regex(
        """(\d{1,4})\s*min(?:utos?)?\s*\(([0-9Il]+(?:[.,]\d+)?)\s*(km|m)\)""",
        RegexOption.IGNORE_CASE,
    )

    fun extract(offer: Map<String, Any>, lines: List<String>): Map<String, Any> {
        val platform = offer["platform_name"]
        if (platform != "Uber" && platform != "99") return emptyMap()
        val totalKm = (offer["km_total"] as? Number)?.toDouble() ?: return emptyMap()
        val minutes = (offer["minutos_total"] as? Number)?.toInt() ?: return emptyMap()
        val matches = stats.findAll(lines.joinToString("\n")).take(3).toList()
        if (matches.size != 2) return emptyMap()
        val legs = matches.map { match ->
            val (time, distance, unit) = match.destructured
            val meters = unit.equals("m", ignoreCase = true)
            if (platform == "Uber" && (meters || distance.any { it == 'I' || it == 'l' })) return emptyMap()
            val value = distance.replace('I', '1').replace('l', '1').replace(',', '.')
                .toDoubleOrNull() ?: return emptyMap()
            if (!value.isFinite()) return emptyMap()
            time.toInt() to if (meters) value / 1000.0 else value
        }
        val (pickup, trip) = legs
        if (pickup.first + trip.first != minutes || abs(pickup.second + trip.second - totalKm) > 0.000001) {
            return emptyMap()
        }
        return mapOf("offer_legs" to mapOf(
            "pickup_minutes" to pickup.first, "pickup_km" to pickup.second,
            "trip_minutes" to trip.first, "trip_km" to trip.second,
        ))
    }
}
