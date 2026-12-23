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
        var cards = 0
        var duplicates = 0
        var error: String? = null
    }

    private val apps = mapOf("Uber" to Counts(), "99" to Counts(), "GooglePhotos" to Counts())
    private var photoPlatform: String? = null
    @Volatile var photoStatus: String? = null

    @Synchronized
    fun photoOffer(platform: String) {
        photoPlatform = platform
        record("GooglePhotos", "offer")
    }

    @Synchronized
    fun record(app: String?, stage: String, code: Int? = null) {
        val counts = apps[app] ?: return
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
            "card" -> counts.cards++
            "duplicate" -> {
                counts.duplicates++
                if (app == "GooglePhotos") photoStatus = "Releitura bloqueada"
            }
            "ocr_start_failure", "ocr_failure" -> if (app == "GooglePhotos") {
                counts.failures++
                counts.error = "Falha ao processar o print"
            }
            "ocr_screenshot_failure" -> counts.error = "Captura recusada pelo Android (código $code)"
            "ocr_screenshot_request_throw", "ocr_bitmap_null" -> counts.error = "Falha na captura"
            "ocr_parse_failure" -> counts.error = "Falha na leitura da oferta"
            "ocr_watchdog_timeout" -> counts.error = "Tempo de leitura esgotado"
            "card_failure" -> counts.error = "Falha ao abrir o card"
        }
        if (counts.error != previousError) counts.error = clock.format(Date()) + " · " + counts.error
    }

    @Synchronized
    fun failure(app: String, phase: String, error: Throwable) {
        val counts = apps[app] ?: return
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
            (code?.let { " · ML Kit $it" } ?: "") + "\n$detail\nOrigem (156)\n$frames"
    }

    @Synchronized
    fun summary(app: String): String {
        val c = apps.getValue(app)
        return "Eventos: ${c.events} · Capturas: ${c.captures}\n" +
            "Sem texto: ${c.empty} · Falhas OCR: ${c.failures}\n" +
            "Com texto: ${c.texts} · Ofertas: ${c.offers} · Cards: ${c.cards}" +
            "\nReleituras bloqueadas: ${c.duplicates}" +
            (if (app == "GooglePhotos" && photoPlatform != null) "\nÚltimo print reconhecido: $photoPlatform" else "") +
            (if (app == "GooglePhotos" && photoStatus != null) "\nÚltima análise: $photoStatus" else "") +
            (c.lastOffer?.let { "\nÚltima oferta: $it" } ?: "") +
            (c.lastOcrError?.let { "\nÚltimo erro OCR: $it" } ?: "") +
            (c.error?.let { "\nOutra falha: $it" } ?: "")
    }
}
