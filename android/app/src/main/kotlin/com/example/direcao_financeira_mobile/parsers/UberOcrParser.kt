package com.example.direcao_financeira_mobile.parsers

import java.text.Normalizer

class UberOcrParser {
    data class OcrLine(
        val text: String,
        val left: Int,
        val top: Int,
        val right: Int,
        val bottom: Int,
    )

    private val priceRegex = Regex(
        """\bR[ \t]*[\x24S][ \t]*(\d{1,4})[ \t]*[.,][ \t]*(\d)[ \t]*(\d)(?!\d|[.,]\d|\s*/\s*(?:km|h))""",
        RegexOption.IGNORE_CASE,
    )
    private val routeStatsRegex = Regex(
        """\b(\d{1,3})\s*min(?:utos?)?\.?\s*\(?\s*(\d+(?:[.,]\s*\d+)?)\s*(km|m)\b[ \t]*\)?""",
        RegexOption.IGNORE_CASE,
    )
    private val uberHeader = Regex("""\b(?:uber\w*|comfort|black)\b""", RegexOption.IGNORE_CASE)
    private val partialTime = Regex("""\b\d{1,3}\s*min(?:utos?)?\.?\s*\(?\s*$""", RegexOption.IGNORE_CASE)
    private val currencyOnly = Regex("""R\s*[\x24S]""", RegexOption.IGNORE_CASE)
    private val ratingRegex = Regex("""\b([1-5][.,]\s*\d{1,2})\s*\(\s*(\d+)\s*\)""")
    private val decimalGap = Regex("""(?<=\d)([.,])\s+(?=\d)""")

    fun parsePositionedOffer(
        rawText: String,
        ocrLines: List<OcrLine>,
    ): Map<String, Any>? {
        if (rawText.isBlank() || ocrLines.isEmpty()) {
            return null
        }

        val rows = joinFragments(visualRows(ocrLines))
        val firstLeg = rows.indexOfFirst { routeStatsRegex.containsMatchIn(it.text) }
        if (firstLeg <= 0) return null
        val header = rows.take(firstLeg)
        val fare = header.filter { priceRegex.containsMatchIn(it.text) }
            .maxByOrNull { it.bottom - it.top } ?: return null
        // The category badge can sit far above a tightly cropped price box.
        val badge = header.lastOrNull { uberHeader.containsMatchIn(it.text) } ?: return null
        val top = minOf(badge.top, fare.top)
        val card = rows.filter { it.top >= top && (it === fare || !priceRegex.containsMatchIn(it.text)) }
            .map { it.text }
        return parseOffer(card.joinToString("\n"), card)
    }

    private fun joinFragments(rows: List<OcrLine>): List<OcrLine> {
        val result = mutableListOf<OcrLine>()
        for (row in rows) {
            val prev = result.lastOrNull()
            if (prev != null && row.top - prev.bottom <= maxOf(prev.bottom - prev.top, row.bottom - row.top)) {
                val time = partialTime.containsMatchIn(prev.text)
                val currency = currencyOnly.matches(prev.text)
                if (time || currency) {
                    val joined = prev.text + " " + row.text
                    if ((time && routeStatsRegex.containsMatchIn(joined)) ||
                        (currency && priceRegex.containsMatchIn(joined))
                    ) {
                        result[result.lastIndex] = prev.copy(text = joined, bottom = row.bottom)
                        continue
                    }
                }
            }
            result.add(row)
        }
        return result
    }

    /** ML Kit can report the currency symbol, digits and distance as separate blocks. */
    private fun visualRows(lines: List<OcrLine>): List<OcrLine> {
        val rows = mutableListOf<OcrLine>()
        val parts = mutableListOf<OcrLine>()
        fun flush() {
            if (parts.isEmpty()) return
            parts.sortBy { it.left }
            val text = parts.joinToString(" ") { it.text.trim() }
            rows.add(
                OcrLine(
                    text, parts.first().left, parts.minOf { it.top },
                    parts.maxOf { it.right }, parts.maxOf { it.bottom },
                ),
            )
            parts.clear()
        }
        for (line in lines.sortedBy { it.top }) {
            if (line.text.isBlank()) continue
            val anchor = parts.firstOrNull()
            if (anchor != null) {
                val overlap = minOf(anchor.bottom, line.bottom) - maxOf(anchor.top, line.top)
                val height = minOf(anchor.bottom - anchor.top, line.bottom - line.top)
                if (overlap <= 0 || overlap * 2 < height) flush()
            }
            if (parts.none { it.text == line.text && it.left < line.right && line.left < it.right }) {
                parts.add(line)
            }
        }
        flush()
        return rows
    }

    fun parseOffer(rawText: String, lines: List<String>): Map<String, Any>? {
        val amount = priceRegex.find(rawText)?.groupValues ?: return null
        val price = "R$ " + amount[1] + "," + amount[2] + amount[3]
        val stats = routeStatsRegex.findAll(rawText.replace(decimalGap, "$1")).toList()
        if (stats.size < 2 || !uberHeader.containsMatchIn(rawText)) return null

        fun distanceKm(match: MatchResult): Double {
            val value = match.groupValues[2].replace(",", ".").toDouble()
            return if (match.groupValues[3].equals("m", ignoreCase = true)) value / 1000.0 else value
        }

        var totalMinutes = 0
        var totalKm = 0.0
        stats.forEach { match ->
            totalMinutes += match.groupValues[1].toIntOrNull() ?: 0
            totalKm += distanceKm(match)
        }

        val addresses = extractAddresses(lines)
        val profile = ratingRegex.find(rawText)?.groupValues
        val rating = profile?.get(1)?.replace(" ", "")?.replace('.', ',')
            ?.takeIf { (it.replace(',', '.').toDoubleOrNull() ?: 0.0) in 1.0..5.0 }

        return mutableMapOf<String, Any>().apply {
            put("app", "Uber")
            put("platform_name", "Uber")
            put("valor_bruto", price)
            put("pickup_minutes", stats.first().groupValues[1].toIntOrNull() ?: 0)
            put("pickup_km", distanceKm(stats.first()))
            put("km_total", totalKm)
            put("minutos_total", totalMinutes)
            put("avaliacao", rating.orEmpty())
            put("corridas_total", profile?.get(2)?.toIntOrNull() ?: 0)
            put("passenger_name", "")
            put("perfil_passageiro", "")
            put("origin_address", addresses.first ?: "")
            put("destination_address", addresses.second ?: "")
            put("tipo_corrida", extractRideType(lines) ?: "Uber")
            put("forma_pagamento", "")
        }
    }

    private fun extractRideType(lines: List<String>): String? {
        return lines.firstOrNull { line ->
            val normalized = normalize(line)
            normalized.contains("uberx") ||
                normalized.contains("comfort") ||
                normalized.contains("black")
        }?.trim()
    }

    private fun extractAddresses(lines: List<String>): Pair<String?, String?> {
        val legs = lines.indices.filter { routeStatsRegex.containsMatchIn(lines[it]) }
        if (legs.size < 2) return null to null
        fun address(start: Int, end: Int): String? {
            val parts = mutableListOf<String>()
            val match = routeStatsRegex.find(lines[start]) ?: return null
            val inline = lines[start].substring(match.range.last + 1).trim()
            if (isAddressCandidate(inline)) parts.add(inline)
            for (index in start + 1 until end) {
                val part = lines[index].trim()
                if (normalize(part).startsWith("aceitar")) break
                if (isAddressCandidate(part)) parts.add(part)
            }
            return parts.joinToString(" ").ifBlank { null }
        }
        return address(legs[0], legs[1]) to address(legs.last(), lines.size)
    }

    private fun isAddressCandidate(line: String): Boolean {
        val trimmed = line.trim()
        val normalized = normalize(trimmed)

        if (trimmed.length < 6 || !trimmed.any { it.isLetter() }) {
            return false
        }

        if (priceRegex.containsMatchIn(trimmed) || routeStatsRegex.containsMatchIn(trimmed)) {
            return false
        }

        val blockedTerms =
            listOf(
                "aceitar",
                "uberx",
                "uber",
                "comfort",
                "black",
                "r$",
            )

        return blockedTerms.none { normalized.contains(it) }
    }

    private fun normalize(value: String): String {
        val normalized =
            Normalizer.normalize(value, Normalizer.Form.NFD)
                .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")

        return normalized.lowercase().replace(Regex("\\s+"), " ").trim()
    }
}
