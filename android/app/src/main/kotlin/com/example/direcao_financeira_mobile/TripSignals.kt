package com.example.direcao_financeira_mobile

import java.text.Normalizer

internal object TripSignals {
    private val accents = Regex("""\p{M}+""")
    private val end = Regex("""\b(viagem concluida|viagem finalizada|viagem encerrada|avalie (o |a )?(usuario|passageir[oa])|quanto voce recebeu|pagamento recebido|seus ganhos nesta viagem)\b""")
    private val active = Regex("""\b(encerrar viagem|finalizar viagem|concluir viagem|a caminho do destino|viagem em andamento|destino de desembarque|desembarque de [a-z]+|deixar [a-z]+ no destino)\b""")
    private val blocked = Regex("""\b(cancelad[ao]|cancelar viagem|aceitar|iniciar viagem|encontro com|historico de viagens|solicitacao expirou)\b""")
    fun action(raw: String, phase: String): String? {
        val text = Normalizer.normalize(raw.lowercase(), Normalizer.Form.NFD)
            .replace(accents, "").replace(Regex("""\s+"""), " ")
        if (blocked.containsMatchIn(text)) return null
        return when {
            phase == "IN_PROGRESS" && end.containsMatchIn(text) -> "end"
            phase == "ACCEPTED" && active.containsMatchIn(text) && !end.containsMatchIn(text) -> "start"
            else -> null
        }
    }
}
