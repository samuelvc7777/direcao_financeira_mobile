package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

/** Extract only the signals needed for matching. Never forward the OCR frame or rider name. */
internal object PickupNavigation {
    data class Line(val text: String, val left: Int, val top: Int, val right: Int, val bottom: Int)
    private val meeting = Regex("""\bencontro com [a-z]{2,}\b""")
    private val pickup99 = Regex("""\b(cheguei (ao|no) embarque|ir para o embarque|a caminho do embarque|cheguei ao local)\b""")
    private val blocked = Regex("""\b(aceitar|selecionar|recusar|nova oferta|radar de viagens|cancelad[ao]|expirou|recusad[ao]|buscando viagens|procurando corridas)\b|r\$""")
    private val minutes = Regex("""\b(\d{1,3})\s*min(?:utos?)?\b""")
    private val distance = Regex("""\b(\d+(?:[.,]\d+)?)\s*(km|m)\b""")
    private val street = Regex("""^(?:rua|r\.?|avenida|av\.?|travessa|alameda|praca)\s+.+?,?\s+\d{1,6}\b""")
    private val turn = Regex("""\b(para|vire|siga|entre|direita|esquerda|retorne)\b""")
    private val postalCode = Regex("""\b\d{5}[- ]?\d{3}\b""")
    private val accents = Regex("""\p{M}+""")
    private val spaces = Regex("""\s+""")

    fun description(signal: Map<String, Any>): String {
        val prefix = "${signal["platform"]} · Embarque detectado"
        val minutes = signal["minutes"]
        val km = signal["km"] as? Double
        return when {
            minutes != null && km != null -> "$prefix · $minutes min · ${km.toString().replace('.', ',')} km"
            signal["address"] != null -> "$prefix · Endereço identificado"
            else -> prefix
        }
    }

    fun detect(source: String, lines: List<Line>, height: Int): Map<String, Any>? {
        if (height <= 0) return null
        val normalized = lines.map {
            it.copy(text = Normalizer.normalize(it.text.lowercase(), Normalizer.Form.NFD)
                .replace(accents, "").replace(spaces, " ").trim())
        }
        if (normalized.any { blocked.containsMatchIn(it.text) }) return null
        val footer = normalized.filter { it.top >= height * 0.56 }
        val meetings = footer.filter { meeting.containsMatchIn(it.text) }
        val markers99 = footer.filter { pickup99.containsMatchIn(it.text) }
        val preview = footer.any { it.text.contains("navegar") } &&
            footer.any { it.text.contains("gravar audio") }
        if (markers99.isNotEmpty() && (meetings.isNotEmpty() || preview)) return null
        val platform = when {
            meetings.size == 1 || preview -> "Uber"
            markers99.size == 1 -> "99"
            else -> return null
        }
        if (source != "GooglePhotos" && source != platform) return null
        val signal = mutableMapOf<String, Any>("platform" to platform, "photo" to (source == "GooglePhotos"))
        // Only a numbered street in the postal address block, never a turn or a map label.
        if (preview && meetings.isEmpty()) {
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
        val marker = (meetings + markers99).singleOrNull() ?: return null
        val h = (marker.bottom - marker.top).coerceAtLeast(1)
        val nearby = footer.filter {
            abs(it.top - marker.top) <= 4 * h && it.right >= marker.left - h && it.left <= marker.right + h
        }
        val eta = nearby.filter { minutes.containsMatchIn(it.text) }.singleOrNull() ?: return signal
        val km = nearby.filter {
            abs(it.top - eta.top) <= h && distance.containsMatchIn(it.text)
        }.singleOrNull() ?: return signal
        val timeMatch = minutes.findAll(eta.text).singleOrNull() ?: return signal
        val distMatch = distance.findAll(km.text).singleOrNull() ?: return signal
        val value = distMatch.groupValues[1].replace(',', '.').toDoubleOrNull() ?: return signal
        signal["minutes"] = timeMatch.groupValues[1].toInt()
        signal["km"] = if (distMatch.groupValues[2] == "m") value / 1000.0 else value
        return signal
    }
}
