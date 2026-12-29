package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import com.example.direcao_financeira_mobile.parsers.UberOcrParser

internal object OfferOcrLines {
    // Only repair OCR substitutions inside a complete time + distance pair.
    private val routePair = Regex(
        """(?<![\p{L}\d])([0-9Il]{1,3})\s*m[i1l]n(?:ut[o0]s?|s)?\.?\s*[(\[]?\s*([0-9Il]+(?:\s*[.,]\s*[0-9Il]+)?)\s*(k\s*m|m)\b\s*[)\]]?""",
        RegexOption.IGNORE_CASE,
    )
    private fun digits(value: String) = value.filterNot { it.isWhitespace() }
        .replace('I', '1').replace('l', '1').replace('i', '1').replace('L', '1')
    private val currency = Regex("""\bR\s*[$§S](?=\s*\d|\s*$)""", RegexOption.IGNORE_CASE)
    private val leg = Regex(
        """(\d+)\s*min(?:utos?)?\s*\(\s*([0-9Il]+(?:[.,]\d+)?)\s*(km|m)\s*\)""",
        RegexOption.IGNORE_CASE,
    )

    fun normalize(input: List<OcrLine>): List<OcrLine> =
        input.fold(mutableListOf<OcrLine>()) { rows, line ->
            val previous = rows.lastOrNull()
            val joined = previous?.let { "${it.text.trim()} ${line.text.trim()}" }
            if (previous != null && joined != null && routePair.matches(joined)) {
                rows[rows.lastIndex] = OcrLine(
                    joined, minOf(previous.left, line.left), minOf(previous.top, line.top),
                    maxOf(previous.right, line.right), maxOf(previous.bottom, line.bottom),
                )
            } else {
                rows.add(line)
            }
            rows
        }.map { line ->
            val text = currency.replace(line.text) { "R$" }
            line.copy(text = routePair.replace(text) { m ->
                val (minutes, km, unit) = m.destructured
                val measure = if (unit.length == 1) "m" else "km"
                "${digits(minutes)} min (${digits(km)} $measure)"
            })
        }

    fun kilometers(lines: List<OcrLine>) = lines.map { line ->
        line.copy(text = leg.replace(line.text) { match ->
            val (minutes, distance, unit) = match.destructured
            val meters = distance.toIntOrNull()
            if (unit.equals("m", ignoreCase = true) && meters != null) {
                "$minutes min (${meters.toBigDecimal().movePointLeft(3).toPlainString()} km)"
            } else match.value
        })
    }

    fun uber(input: List<OcrLine>) = kilometers(normalize(input)).map {
        UberOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom)
    }
}
