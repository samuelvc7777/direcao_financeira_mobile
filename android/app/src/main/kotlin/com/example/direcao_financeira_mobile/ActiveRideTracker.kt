package com.example.direcao_financeira_mobile

import java.text.Normalizer

/** Called on the service thread. Only the crop decision runs on the OCR executor. */
internal class ActiveRideTracker(private val now: () -> Long) {
    data class Ride(val id: Long, val data: Map<String, Any>, val started: Long)
    private data class Candidate(
        val platform: String, val data: Map<String, Any>, val seen: Long,
        val pickup: String?, val destination: String?, var id: Long? = null,
    )

    private val recent = mutableListOf<Candidate>()
    private var matched: Candidate? = null
    var active: Ride? = null
        private set

    @Synchronized
    fun remember(data: Map<String, Any>) {
        val platform = data["platform_name"] as? String ?: return
        if (active != null || platform !in signals) return
        expire()
        if (recent.size >= 8) forget(recent.first())
        recent += Candidate(platform, data, now(), address(data["origin_address"]), address(data["destination_address"]))
    }

    @Synchronized
    fun saved(token: Long, id: Long): Ride? {
        expire()
        if (id >= 0) return null
        val item = recent.singleOrNull { it.data["detected_at_epoch_ms"] == token } ?: return null
        item.id = id
        return activate()
    }

    @Synchronized
    fun watching(platform: String): Boolean {
        expire()
        return recent.any { it.platform == platform }
    }

    @Synchronized
    fun observe(
        platform: String, raw: String, expired: Boolean = false,
        header: String = "", footer: String = "",
    ): Ride? {
        if (!watching(platform)) return null
        val text = normalize(raw)
        if (expired || rejection.containsMatchIn(text)) {
            recent.filter { it.platform == platform }.forEach(::forget)
            return null
        }
        if (offer.containsMatchIn(text)) return null
        if (platform == "Uber") {
            val bottom = normalize(footer)
            val meeting = meetingPattern.containsMatchIn(bottom)
            val preview = "navegar" in text &&
                ("gravar audio" in bottom || postalCode.containsMatchIn(header))
            if (preview || meeting) {
                val top = normalize(header).replace(turnDistance, " ")
                val candidates = recent.filter { it.platform == platform }
                // A turn instruction can name a nearby street. Only use the numbered pickup
                // in the navigation panel, never street labels in the map.
                val byAddress = candidates.filter {
                    val key = it.pickup
                    key != null && key.last().isDigit() && " $key " in " $top "
                }
                matched = when {
                    byAddress.isNotEmpty() -> byAddress.singleOrNull()
                    preview || numberedStreet.containsMatchIn(top) -> null
                    else -> matchApproach(candidates, footer)
                } ?: return null
                return activate()
            }
        }
        if ("R$" in raw.uppercase()) return null
        val marker = signals.getValue(platform).find(text) ?: return null
        val underway = marker.value.startsWith("finalizar") || marker.value.startsWith("encerrar") ||
            marker.value.contains("em andamento")
        val candidate = recent.singleOrNull {
            val key = if (underway) it.destination else it.pickup
            it.platform == platform && key != null && " $key " in " $text "
        } ?: return null
        matched = candidate
        return activate()
    }

    private fun matchApproach(candidates: List<Candidate>, footer: String): Candidate? {
        // Without a pickup address, never break a tie between Uber offers by ETA.
        val item = candidates.singleOrNull() ?: return null
        if (now() - item.seen > 30_000) return null
        val minutes = (item.data["pickup_minutes"] as? Number)?.toInt() ?: return null
        val km = (item.data["pickup_km"] as? Number)?.toDouble() ?: return null
        val eta = etaPattern.find(footer)?.groupValues?.get(1)?.toIntOrNull() ?: return null
        val distance = distancePattern.find(footer)?.groupValues?.get(1)
            ?.replace(',', '.')?.toDoubleOrNull() ?: return null
        return item.takeIf {
            minutes > 0 && km > 0 && kotlin.math.abs(minutes - eta) <= 1 &&
                kotlin.math.abs(km - distance) <= 0.101
        }
    }

    private fun activate(): Ride? {
        val item = matched ?: return null
        val ride = Ride(item.id ?: return null, item.data, now())
        clear()
        active = ride
        return ride
    }

    @Synchronized
    fun edit(id: Long, data: Map<String, Any>): Ride? {
        // Do not match a manually changed route against an older OCR frame.
        recent.filter { it.id == id }.forEach(::forget)
        val ride = active?.takeIf { it.id == id } ?: return null
        return ride.copy(data = ride.data + data).also { active = it }
    }

    @Synchronized
    fun remove(id: Long) {
        if (active?.id == id) active = null
        recent.filter { it.id == id }.forEach(::forget)
    }

    @Synchronized
    fun clear() {
        recent.clear()
        matched = null
        active = null
    }

    @Synchronized
    fun expire() {
        val cutoff = now() - 90_000
        while (recent.isNotEmpty() && recent.first().seen < cutoff) forget(recent.first())
    }

    private fun forget(item: Candidate) {
        if (matched === item) matched = null
        recent.remove(item)
    }

    private fun address(value: Any?): String? {
        val raw = value as? String ?: return null
        val tokens = normalize(raw).split(' ')
        val number = tokens.indexOfFirst { it.toIntOrNull() != null }
        if (number < 0) {
            // Some Uber offers give only the full street name and locality.
            val streetName = normalize(raw.substringBefore(',').substringBefore(" - "))
            return streetName.takeIf {
                it.split(' ').count { word -> word.length >= 4 && word !in generic } >= 3
            }
        }
        if (tokens.take(number).none { it.length >= 4 && it !in generic }) return null
        return tokens.take(number + 1).joinToString(" ")
    }

    private fun normalize(value: String) = Normalizer.normalize(value.lowercase(), Normalizer.Form.NFD)
        .replace(accents, "").replace(separator, " ").trim()
        .replace(street, "rua").replace(avenue, "avenida")

    private companion object {
        val accents = Regex("\\p{M}+")
        val separator = Regex("[^a-z0-9]+")
        val street = Regex("\\br\\b")
        val avenue = Regex("\\bav\\b")
        val generic = setOf("rua", "avenida", "estrada", "rodovia", "travessa", "alameda", "praca", "numero")
        val rejection = Regex("\\b(solicitacao expirada|viagem cancelada|corrida cancelada|oferta recusada|corrida recusada|solicitacao recusada|buscando viagens|procurando corridas)\\b")
        val offer = Regex("\\b(aceitar|recusar|selecionar|nova oferta|radar de viagens)\\b")
        val meetingPattern = Regex("""\bencontro com [a-z]{2,}\b""")
        val etaPattern = Regex("""\b(\d{1,3})\s*min\b""", RegexOption.IGNORE_CASE)
        val distancePattern = Regex("""\b(\d+(?:[,.]\d+)?)\s*km\b""", RegexOption.IGNORE_CASE)
        val postalCode = Regex("""\b\d{5}[- ]?\d{3}\b""")
        val turnDistance = Regex("""\b\d+\s*(?:m|km)\b""")
        val numberedStreet = Regex("""\b(?:rua|avenida|travessa|alameda|praca) [a-z ]{3,65} \d+\b""")
        val signals = mapOf(
            "Uber" to Regex("\\b(iniciar (uberx|uber x|comfort|black|viagem|moto)|a caminho do embarque|encontre (o passageiro|a passageira)|viagem em andamento|finalizar (viagem|uberx|uber x)|encerrar viagem)\\b"),
            "99" to Regex("\\b(cheguei ao embarque|cheguei no embarque|cheguei ao local|ir para o embarque|a caminho do embarque|iniciar corrida|corrida em andamento|finalizar corrida|encerrar corrida)\\b"),
        )
    }
}
