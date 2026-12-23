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
    private val currency = Regex("""\bR\s*[$§S](?=\s*\d|\s*$)""", RegexOption.IGNORE_CASE)
    private val leg = Regex(
        """(\d+)\s*min(?:utos?)?\s*\(\s*([0-9Il]+(?:[.,]\d+)?)\s*(km|m)\s*\)""",
        RegexOption.IGNORE_CASE,
    )

    data class Result(val offer: Map<String, Any>?, val lines: List<String>, val status: String)

    fun read(input: List<OcrLine>): Result {
        fun rejected(reason: String) = Result(null, emptyList(), reason)
        val lines = input.map { line ->
            val text = currency.replace(line.text) { "R$" }
            line.copy(text = leg.replace(text) { m ->
                val (minutes, km, unit) = m.destructured
                "$minutes min ($km $unit)"
            })
        }
        val labels = lines.map { it.text }
        val text = labels.joinToString("\n")
        if (!text.contains("R$")) {
            if (text.contains("Encontro com", ignoreCase = true) || text.contains("Navegar", ignoreCase = true)) {
                return rejected("Tela de navegação. Confira se a oferta já está no cache.")
            }
            return rejected("Preço não encontrado")
        }
        val routes = route.findAll(text).take(3).toList()
        if (routes.isEmpty()) {
            val offer = meLeva.parsePositionedOcrOffer(text, lines) ?: return rejected("Trechos não encontrados")
            return Result(offer, labels, "MeLevaSJ")
        }
        if (routes.size != 2) return rejected("Esperados dois trechos de uma única oferta")
        val header = text.substring(0, routes.first().range.first)
        val isUber = uberMarker.containsMatchIn(header)
        // A floating 99 icon can be visible alongside the Uber card.
        val is99 = ninetyNineMarker.containsMatchIn(header) ||
            (!isUber && header.lineSequence().any { it.trim() == "99" }) ||
            text.contains("Aceitar por R$", ignoreCase = true)
        if (isUber && is99) return rejected("Sinais de duas plataformas")
        if (!isUber && !is99) return rejected("Plataforma não identificada")
        val offer = if (isUber) {
            val positioned = lines.map { UberOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom) }
            // In a scaled screenshot the price box may be too short to include the UberX badge.
            val parsed = uber.parsePositionedOffer(text, positioned)
                ?: uber.parseOffer(text, labels)
                ?: return rejected("Card Uber incompleto")
            UberOfferFields.clean(parsed, positioned)
        } else {
            val positioned = lines.map { NinetyNineOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom) }
            ninetyNine.parsePositionedOffer(text, positioned) ?: return rejected("Card 99 incompleto")
        }
        if (OfferLegs.extract(offer, labels).isEmpty()) return rejected("Trechos incompletos ou inconsistentes")
        return Result(offer, labels, "Oferta reconhecida")
    }
}
