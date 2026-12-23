package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.UberOcrParser.OcrLine
import kotlin.math.abs

/** Only clean fields of an already recognized Uber offer. Keep all original metrics. */
internal object UberOfferFields {
    private val leg = Regex("""\d+\s*min(?:utos?)?\s*\(\d+(?:[.,]\d+)?\s*km\)""", RegexOption.IGNORE_CASE)
    private val status = Regex(
        """\b(?:voc[eê]\s+est[aá]\s+(?:online|offline)|ficar\s+(?:online|offline)|abrir\s+viagem|buscando\s+viagens)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val button = Regex("""^(?:aceitar|selecionar|recusar)\b""", RegexOption.IGNORE_CASE)

    fun clean(offer: Map<String, Any>, lines: List<OcrLine>): Map<String, Any> {
        val result = offer.toMutableMap()
        result.remove("tipo_corrida")
        val anchors = lines.indices.filter { leg.containsMatchIn(lines[it].text) }
        if (anchors.size < 2) {
            // Fragmented OCR may only match after joining lines.
            for (key in listOf("origin_address", "destination_address")) {
                result[key] = stripStatus(offer[key]?.toString().orEmpty())
            }
            return result
        }
        result["origin_address"] = address(lines, anchors.first(), anchors[1])
        result["destination_address"] = address(lines, anchors.last(), lines.size)
        return result
    }

    private fun stripStatus(text: String) = status.replace(text, " ").trim()

    private fun address(lines: List<OcrLine>, start: Int, end: Int): String {
        val anchor = lines[start]
        val height = (anchor.bottom - anchor.top).coerceAtLeast(1)
        val parts = mutableListOf<String>()
        val inline = stripStatus(anchor.text.substringAfter(leg.find(anchor.text)!!.value))
        if (inline.any(Char::isLetter)) parts.add(inline)
        var bottom = anchor.bottom
        for (i in start + 1 until end) {
            val line = lines[i]
            if (line.top - bottom > 2 * height) break
            if (button.containsMatchIn(line.text) && line.left in anchor.left - height..anchor.right + 4 * height) break
            // The route labels share the left edge of the corresponding ETA, even in split screen.
            if (abs(line.left - anchor.left) > height || line.top < anchor.bottom - height / 2) continue
            val text = stripStatus(line.text)
            if (text.isEmpty()) continue
            if (text.contains("R$") || text.contains("Uber", ignoreCase = true)) break
            if (text.any(Char::isLetter)) {
                parts.add(text)
                bottom = line.bottom
            }
        }
        return parts.joinToString(" ")
    }
}
