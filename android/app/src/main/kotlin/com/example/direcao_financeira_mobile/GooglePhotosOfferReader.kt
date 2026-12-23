package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MeLevaSjParser
import com.example.direcao_financeira_mobile.parsers.MoveSjParser.OcrLine
import com.example.direcao_financeira_mobile.parsers.NinetyNineOcrParser
import com.example.direcao_financeira_mobile.parsers.UberOcrParser

/** The Photos package identifies the viewer, not the ride platform. Use one OCR result. */
internal class GooglePhotosOfferReader(
    private val uber: UberOcrParser,
    private val ninetyNine: NinetyNineOcrParser,
    private val meLeva: MeLevaSjParser,
) {
    private val uberMarker = Regex(
        """\b(?:uber\s*(?:x|comfort|black|moto|flash|green|xl|bag|priority)?|comfort|black)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val ninetyNineMarker = Regex(
        """\b(?:99\s*(?:pop|plus|moto|negocia|táxi|taxi|pro)|perfil|corridas|pgto|cpf verif|priorit[aá]rio|pre[cç]o x|aceitar por|n[aã]o afeta a ta|tarifa base din[aâ]mica|m[aá]quina cart[aã]o|passageiro novo)\b""",
        RegexOption.IGNORE_CASE,
    )
    private val route = Regex("""\d+\s*min(?:utos?)?\s*\(""", RegexOption.IGNORE_CASE)

    fun read(lines: List<OcrLine>): Map<String, Any>? {
        val text = lines.joinToString("\n") { it.text }
        if (!text.contains("R$")) return null
        val routes = route.findAll(text).take(3).toList()
        if (routes.isEmpty()) return meLeva.parsePositionedOcrOffer(text, lines)
        if (routes.size != 2) return null
        val header = text.substring(0, routes.first().range.first)
        val isUber = uberMarker.containsMatchIn(header)
        val is99 = ninetyNineMarker.containsMatchIn(header) ||
            header.lineSequence().any { it.trim() == "99" } ||
            text.contains("Aceitar por R$", ignoreCase = true)
        // The 99 parser can also accept two unbranded legs from an Uber card.
        if (isUber == is99) return null
        val offer = if (isUber) {
            val positioned = lines.map { UberOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom) }
            val parsed = uber.parsePositionedOffer(text, positioned) ?: return null
            UberOfferFields.clean(parsed, positioned)
        } else {
            val positioned = lines.map { NinetyNineOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom) }
            ninetyNine.parsePositionedOffer(text, positioned) ?: return null
        }
        return offer.takeIf { OfferLegs.extract(it, lines.map { line -> line.text }).isNotEmpty() }
    }
}
