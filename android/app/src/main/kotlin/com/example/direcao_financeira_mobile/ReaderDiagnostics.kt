package com.example.direcao_financeira_mobile

import com.google.mlkit.common.MlKitException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Session diagnostics only. Never retain screenshots, OCR text or passenger data. */
internal class ReaderDiagnostics {
    private val clock = SimpleDateFormat("HH:mm:ss", Locale.ROOT)

    private class Counts {
        var lastOffer: String? = null
        var lastOcrError: String? = null
        var events = 0
        var captures = 0
        var texts = 0
        var empty = 0
        var failures = 0
        var offers = 0
        var saved = 0
        var cards = 0
        var duplicates = 0
        var discards = 0
        val discardReasons = linkedMapOf<String, Int>()
        var matchesConfirmed = 0
        var matchesAmbiguous = 0
        var ocrTotalMs = 0L
        var ocrSamples = 0
        var queueWaitTotalMs = 0L
        var queueWaitSamples = 0
        var error: String? = null
    }

    private val apps = mapOf(
        "Uber" to Counts(),
        "99" to Counts(),
        "MoveSj" to Counts(),
        "MeLevaSJ" to Counts(),
        "GooglePhotos" to Counts(),
    )
    private var photoPlatform: String? = null
    @Volatile var photoStatus: String? = null
    @Volatile var activeRideSummary: String = "Nenhuma"
    @Volatile var nextRideSummary: String = "Nenhuma"
    @Volatile var simultaneousOffersCount: Int = 0
    @Volatile var activeRidePanelState: String = "Oculto"
    @Volatile var trafficLightOverlayState: String = "Oculto"

    @Synchronized
    fun photoOffer(platform: String) {
        photoPlatform = platform
        record("GooglePhotos", "offer")
    }

    @Synchronized
    fun recordDiscard(app: String?, reason: String) {
        val counts = apps[canonicalKey(app)] ?: return
        counts.discards++
        counts.discardReasons[reason] = (counts.discardReasons[reason] ?: 0) + 1
    }

    @Synchronized
    fun recordTiming(app: String?, queueWaitMs: Long, ocrDurationMs: Long) {
        val counts = apps[canonicalKey(app)] ?: return
        if (queueWaitMs >= 0L) {
            counts.queueWaitTotalMs += queueWaitMs
            counts.queueWaitSamples++
        }
        if (ocrDurationMs >= 0L) {
            counts.ocrTotalMs += ocrDurationMs
            counts.ocrSamples++
        }
    }

    @Synchronized
    fun recordMatch(app: String?, ambiguous: Boolean) {
        val counts = apps[canonicalKey(app)] ?: return
        if (ambiguous) counts.matchesAmbiguous++ else counts.matchesConfirmed++
    }

    @Synchronized
    fun recordSaved(app: String?) {
        val counts = apps[canonicalKey(app)] ?: return
        counts.saved++
    }

    @Synchronized
    fun record(app: String?, stage: String, code: Int? = null) {
        val counts = apps[canonicalKey(app)] ?: return
        val previousError = counts.error
        when (stage) {
            "event" -> counts.events++
            "ocr_screenshot_success" -> counts.captures++
            "text" -> counts.texts++
            "empty" -> counts.empty++
            "offer" -> {
                counts.offers++
                counts.lastOffer = clock.format(Date())
            }
            "saved" -> counts.saved++
            "card" -> counts.cards++
            "duplicate" -> {
                counts.duplicates++
                if (canonicalKey(app) == "GooglePhotos") photoStatus = "Releitura bloqueada"
            }
            "ocr_start_failure", "ocr_failure" -> {
                counts.failures++
                counts.error = if (canonicalKey(app) == "GooglePhotos") "Falha ao processar o print" else "Falha OCR"
            }
            "ocr_screenshot_failure" -> {
                counts.failures++
                counts.error = "Captura recusada pelo Android (código $code)"
            }
            "ocr_screenshot_request_throw", "ocr_bitmap_null" -> {
                counts.failures++
                counts.error = "Falha na captura"
            }
            "ocr_parse_failure" -> {
                counts.failures++
                counts.error = "Falha na leitura da oferta"
            }
            "ocr_watchdog_timeout" -> {
                counts.failures++
                counts.error = "Tempo de leitura esgotado"
            }
            "card_failure" -> counts.error = "Falha ao abrir o card"
        }
        if (counts.error != previousError) counts.error = clock.format(Date()) + " · " + counts.error
    }

    @Synchronized
    fun failure(app: String, phase: String, error: Throwable) {
        val counts = apps[canonicalKey(app)] ?: return
        counts.failures++
        val chain = generateSequence(error) { it.cause }.take(4).toList()
        val code = chain.filterIsInstance<MlKitException>().firstOrNull()?.errorCode
        val detail = chain.joinToString("\n") { cause ->
            val message = cause.message.orEmpty().take(240)
                .replace(Regex("""(?:https?://|/)[^\s]+"""), "[caminho]")
                .replace(Regex("""[\w.+-]+@[\w.-]+|\d{7,}"""), "[omitido]")
                .replace(Regex("""\s+"""), " ").trim()
            listOf(cause.javaClass.simpleName, message).filter { it.isNotBlank() }.joinToString(" · ")
        }
        val frames = chain.last().stackTrace.take(10).joinToString("\n") {
            it.className + "." + it.methodName + ":" + it.lineNumber
        }
        counts.lastOcrError = clock.format(Date()) + " · $phase" +
            (code?.let { " · ML Kit $it" } ?: "") + "\n$detail\nOrigem (171)\n$frames"
    }

    @Synchronized
    fun resetCounters() {
        apps.values.forEach { c ->
            c.lastOffer = null
            c.lastOcrError = null
            c.events = 0
            c.captures = 0
            c.texts = 0
            c.empty = 0
            c.failures = 0
            c.offers = 0
            c.saved = 0
            c.cards = 0
            c.duplicates = 0
            c.discards = 0
            c.discardReasons.clear()
            c.matchesConfirmed = 0
            c.matchesAmbiguous = 0
            c.ocrTotalMs = 0L
            c.ocrSamples = 0
            c.queueWaitTotalMs = 0L
            c.queueWaitSamples = 0
            c.error = null
        }
        photoPlatform = null
        photoStatus = null
    }

    @Synchronized
    fun summary(app: String, queued: Int = 0): String {
        val c = apps[canonicalKey(app)] ?: return ""
        val avgOcr = if (c.ocrSamples > 0) "${c.ocrTotalMs / c.ocrSamples} ms" else "-"
        val avgWait = if (c.queueWaitSamples > 0) "${c.queueWaitTotalMs / c.queueWaitSamples} ms" else "-"
        val discardDetail = if (c.discardReasons.isEmpty()) "" else {
            " (" + c.discardReasons.entries.joinToString(", ") { "${it.key}: ${it.value}" } + ")"
        }
        return "Eventos: ${c.events} · Capturas: ${c.captures}\n" +
            "Ofertas reconhecidas: ${c.offers} · Salvas: ${c.saved} · Cards: ${c.cards}\n" +
            "Duplicidades bloqueadas: ${c.duplicates} · Descartes: ${c.discards}$discardDetail\n" +
            "Na fila: $queued · Falhas: ${c.failures}\n" +
            "OCR médio: $avgOcr · Espera fila: $avgWait\n" +
            "Correspondências: ${c.matchesConfirmed} · Ambíguas: ${c.matchesAmbiguous}" +
            (if (canonicalKey(app) == "GooglePhotos" && photoPlatform != null) "\nÚltimo print reconhecido: $photoPlatform" else "") +
            (if (canonicalKey(app) == "GooglePhotos" && photoStatus != null) "\nÚltima análise: $photoStatus" else "") +
            (c.lastOffer?.let { "\nÚltima oferta: $it" } ?: "") +
            (c.lastOcrError?.let { "\nÚltimo erro OCR: $it" } ?: "") +
            (c.error?.let { "\nOutra falha: $it" } ?: "")
    }

    private fun canonicalKey(app: String?): String? {
        if (app.isNullOrBlank()) return null
        return when {
            app.equals("GooglePhotos", ignoreCase = true) -> "GooglePhotos"
            else -> OfferIdentity.canonicalPlatform(app)
        }
    }
}
