package com.example.direcao_financeira_mobile

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityService.TakeScreenshotCallback
import android.app.KeyguardManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.hardware.HardwareBuffer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import com.example.direcao_financeira_mobile.parsers.MeLevaSjParser
import com.example.direcao_financeira_mobile.parsers.MoveSjParser
import com.example.direcao_financeira_mobile.parsers.NinetyNineOcrParser
import com.example.direcao_financeira_mobile.parsers.UberOcrParser
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel
import java.net.HttpURLConnection
import java.net.URL
import org.json.JSONArray
import org.json.JSONObject
import java.text.Normalizer
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class ScreenReaderService : AccessibilityService() {
    private val logTag = "DF-MoveSjDebug"
    private val lockLogPrefix = "LOCK_DEBUG"
    private val ninetyNineDriverPackages =
        setOf(
            "com.app99.driver",
            "com.nineninetaxis.driver",
            "com.taxis99.driver",
            "com.taxis99",
        )
    private val uberDriverPackages =
        setOf(
            "com.ubercab.driver",
        )
    private val moveSjDriverPackage = "br.com.devbase.movesj.prestador"
    private val meLevaSjDriverPackage = "br.com.melevasj.taxi.drivermachine"
    private val googlePhotosPackage = "com.google.android.apps.photos"
    private val minimumProcessingIntervalMs = 350L
    private val minimumOcrIntervalMs = 0L
    private val minimumMoveSjOcrIntervalMs = 0L
    private val ninetyNineReadDelayMs = 0L
    private val ninetyNineRetryDelayMs = 220L
    private val maxNinetyNineOcrAttempts = 3
    private val uberReadDelayMs = 0L
    private val uberRetryDelayMs = 220L
    private val maxUberOcrAttempts = 3
    private val moveSjReadDelayMs = 0L
    private val moveSjRetryDelayMs = 350L
    private val maxMoveSjOcrAttempts = 2
    private val maxPhotoAttempts = 3
    private val ocrWatchdogTimeoutMs = 8000L
    private val overlayDisplayDelayMs = 0L
    private val duplicateOfferWindowMs = 20000L

    private val moveSjParser = MoveSjParser()
    private val meLevaSjParser = MeLevaSjParser()
    private val ninetyNineOcrParser = NinetyNineOcrParser()
    private val uberOcrParser = UberOcrParser()
    private val photosReader = GooglePhotosOfferReader(uberOcrParser, ninetyNineOcrParser, meLevaSjParser)
    private val rideOfferDuplicateGuard = RideOfferDuplicateGuard(duplicateOfferWindowMs)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ocrExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private var floatingOverlay: FloatingOverlay? = null
    private var rideOfferNotificationDispatcher: RideOfferNotificationDispatcher? = null
    private var lastOfferData: Map<String, Any>? = null
    private var lastProcessedPackage: String? = null
    private var lastProcessedAtElapsed = 0L
    private var lastOcrAtElapsed = 0L
    private var lastAcceptedOfferAtElapsed = 0L
    private var lastAcceptedOfferSignature = ""
    private var lastAcceptedMoveSjCoreSignature = ""
    private var lastAcceptedPassengerRouteSignature = ""
    private var ocrInFlight = false
    private var activeOcrToken = 0
    private var ocrWatchdogRunnable: Runnable? = null
    private var pendingNinetyNineRunnable: Runnable? = null
    private var pendingUberRunnable: Runnable? = null
    private var pendingMoveSjRunnable: Runnable? = null
    private var pendingPhotoRunnable: Runnable? = null
    private var pendingMoveSjOcrRequest: PendingMoveSjOcrRequest? = null
    private var pendingOverlayRunnable: Runnable? = null

    private val diagnostics = ReaderDiagnostics()
    private val navigationUntil = java.util.concurrent.ConcurrentHashMap<String, Long>()
    @Volatile private var navigationErrors = 0

    private val trip by lazy { ActiveRideOverlay(this) { channel } }

    companion object {
        fun showActiveRide(data: Map<*, *>?) {
            connected?.trip?.show(data)
        }

        @Volatile private var connected: ScreenReaderService? = null
        @Volatile var selectingPhoto = false

        fun photoTestEnabled() = connected?.canReadPhotos() == true

        fun readSelectedPhoto(uri: android.net.Uri, result: MethodChannel.Result) {
            val service = connected
            if (service == null || !service.canReadPhotos()) {
                result.success("O leitor do Google Fotos está desativado.")
                return
            }
            service.processSelectedPhoto(uri, result)
        }

        fun readerStatus(context: Context, enabled: Boolean): String = buildString {
            appendLine("Android API ${Build.VERSION.SDK_INT}")
            appendLine((context.applicationContext as DriverApplication).mlKitStatus)
            appendLine(when {
                Build.VERSION.SDK_INT < 30 -> "A captura exige Android 11 ou superior."
                !hasDisclosureConsent(context) -> "Ative o Semáforo na aba Jornada e confirme a autorização."
                !enabled -> "Ative a acessibilidade do Direção Financeira."
                connected == null -> "Serviço desconectado. Desative e reative a acessibilidade do app."
                !SettingsManager.shouldKeepRuntimeActive() -> "Serviço conectado · Monitoramento inativo"
                !SettingsManager.shouldShowTrafficLight() -> "Serviço conectado. Ligue o Semáforo na aba Jornada."
                else -> "Serviço conectado · Semáforo ligado"
            })
            for (app in listOf("Uber", "99", "GooglePhotos")) {
                val state = if (SettingsManager.isMonitoredAppEnabled(app)) "monitorado" else "desativado"
                val label = if (app == "GooglePhotos") "Google Fotos" else app
                appendLine("\n$label · $state")
                connected?.let { appendLine(it.diagnostics.summary(app)) }
            }
            appendLine("\nContadores desde a conexão do serviço. Uma oferta pode aparecer em várias capturas.")
            append("Falhas na leitura de navegação: ${connected?.navigationErrors ?: 0}")
        }

        private const val CONSENT_PREFERENCES = "accessibility_disclosure"
        private const val CONSENT_KEY = "traffic_light_disclosure_v1_accepted"

        fun hasDisclosureConsent(context: Context): Boolean =
            context.getSharedPreferences(CONSENT_PREFERENCES, Context.MODE_PRIVATE)
                .getBoolean(CONSENT_KEY, false)

        fun recordDisclosureConsent(context: Context) {
            context.getSharedPreferences(CONSENT_PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(CONSENT_KEY, true)
                .apply()
        }

        private const val pendingDetectedRidesPrefs = "df_pending_detected_rides"
        private const val pendingDetectedRidesKey = "items"
        private const val pendingDetectedRidesLimit = 200
        private var channel: MethodChannel? = null

        fun setMethodChannel(methodChannel: MethodChannel) {
            channel = methodChannel
        }

        fun consumePendingDetectedRides(context: Context): List<Map<String, Any?>> {
            val prefs =
                context.applicationContext.getSharedPreferences(
                    pendingDetectedRidesPrefs,
                    Context.MODE_PRIVATE,
                )
            val raw = prefs.getString(pendingDetectedRidesKey, null) ?: return emptyList()
            val items =
                runCatching {
                    val array = JSONArray(raw)
                    buildList {
                        for (index in 0 until array.length()) {
                            val json = array.optJSONObject(index) ?: continue
                            add(jsonObjectToMap(json))
                        }
                    }
                }.getOrDefault(emptyList())

            prefs.edit().remove(pendingDetectedRidesKey).apply()
            return items
        }

        private fun enqueuePendingDetectedRide(
            context: Context,
            data: Map<String, Any>,
        ) {
            val appContext = context.applicationContext
            val prefs =
                appContext.getSharedPreferences(
                    pendingDetectedRidesPrefs,
                    Context.MODE_PRIVATE,
                )
            val current =
                runCatching {
                    JSONArray(prefs.getString(pendingDetectedRidesKey, "[]"))
                }.getOrDefault(JSONArray())

            current.put(mapToJsonObject(data))

            while (current.length() > pendingDetectedRidesLimit) {
                current.remove(0)
            }

            prefs.edit().putString(pendingDetectedRidesKey, current.toString()).apply()
        }

        private fun mapToJsonObject(data: Map<String, Any>): JSONObject {
            val json = JSONObject()
            data.forEach { (key, value) ->
                json.put(key, value)
            }
            return json
        }

        private fun jsonObjectToMap(json: JSONObject): Map<String, Any?> =
            buildMap {
                val keys = json.keys()
                while (keys.hasNext()) {
                    val key = keys.next()
                    val value = json.opt(key)
                    put(key, if (value == JSONObject.NULL) null else value)
                }
            }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        SettingsManager.initialize(this)
        floatingOverlay = FloatingOverlay(this)
        connected = this
        if (SettingsManager.shouldShowTrafficLight()) trip.restore()
        rideOfferNotificationDispatcher = RideOfferNotificationDispatcher(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        // Photos may switch images inside the same viewer window.
        if (event.packageName?.toString() != googlePhotosPackage &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) return
        if (!hasDisclosureConsent(this)) return

        logLockscreenEvent("event_received", event = event)

        if (!SettingsManager.shouldKeepRuntimeActive()) {
            trip.hide()
            cancelPhotoRead()
            pendingOverlayRunnable?.let(mainHandler::removeCallbacks)
            pendingMoveSjRunnable?.let(mainHandler::removeCallbacks)
            pendingNinetyNineRunnable?.let(mainHandler::removeCallbacks)
            pendingUberRunnable?.let(mainHandler::removeCallbacks)
            ocrWatchdogRunnable?.let(mainHandler::removeCallbacks)
            pendingOverlayRunnable = null
            pendingMoveSjRunnable = null
            pendingNinetyNineRunnable = null
            pendingUberRunnable = null
            ocrWatchdogRunnable = null
            ocrInFlight = false
            floatingOverlay?.hide()
            lastOfferData = null
            logLockscreenMessage("runtime_inactive_skip")
            return
        }

        if (!SettingsManager.shouldShowTrafficLight()) {
            trip.hide()
            cancelPhotoRead()
            logLockscreenMessage("traffic_light_disabled_skip")
            return
        }

        val packageName = event.packageName?.toString()
        if (
            packageName.isNullOrBlank() ||
                !isSupportedRidePackage(packageName) ||
                !isRelevantMonitoredPackage(packageName)
        ) {
            logLockscreenEvent(
                "package_filtered",
                event = event,
                extra =
                    mapOf(
                        "isSupportedRidePackage" to (!packageName.isNullOrBlank() && isSupportedRidePackage(packageName)),
                        "isRelevantMonitoredPackage" to (!packageName.isNullOrBlank() && isRelevantMonitoredPackage(packageName)),
                    ),
            )
            return
        }

        diagnostics.record(resolveAppKey(packageName), "event")
        if (packageName == googlePhotosPackage) {
            if (selectingPhoto) return
            // Wait until the viewer finishes opening or sliding to the next image.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) schedulePhotoRead(event.displayId, 1)
            return
        }
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) cancelPhotoRead()
        if (shouldThrottle(packageName)) {
            logLockscreenEvent(
                "throttled",
                event = event,
                extra =
                    mapOf(
                        "shouldThrottle" to shouldThrottle(packageName),
                    ),
            )
            return
        }

        if (isNinetyNineContext(packageName)) {
            logLockscreenEvent("schedule_99_processing", event = event)
            scheduleNinetyNineProcessing(packageName, event.displayId)
            return
        }

        if (isUberContext(packageName)) {
            logLockscreenEvent("schedule_uber_processing", event = event)
            scheduleUberProcessing(packageName, event.displayId)
            return
        }

        val sourceAppKey =
            when (packageName) {
                moveSjDriverPackage -> "MoveSj"
                meLevaSjDriverPackage -> "MeLevaSJ"
                else -> "MoveSj"
            }

        logLockscreenEvent(
            "movesj_schedule_ocr_processing",
            event = event,
            extra = mapOf("sourceAppKey" to sourceAppKey),
        )
        scheduleMoveSjOcrProcessing(event.displayId, sourceAppKey = sourceAppKey)
    }

    private fun cancelPhotoRead() {
        pendingPhotoRunnable?.let(mainHandler::removeCallbacks)
        pendingPhotoRunnable = null
    }

    private fun schedulePhotoRead(displayId: Int, attempt: Int) {
        // A stream of content updates must not postpone the first capture indefinitely.
        if (pendingPhotoRunnable != null) return
        pendingPhotoRunnable = Runnable {
            pendingPhotoRunnable = null
            if (!canReadPhotos()) return@Runnable
            if (ocrInFlight) {
                if (attempt < maxPhotoAttempts) schedulePhotoRead(displayId, attempt + 1)
                return@Runnable
            }
            requestMoveSjOcr(displayId, attempt, "GooglePhotos")
        }.also { mainHandler.postDelayed(it, if (attempt == 1) 450L else 700L) }
    }

    private fun scheduleMoveSjOcrProcessing(
        displayId: Int,
        attempt: Int = 1,
        sourceAppKey: String = "MoveSj",
    ) {
        pendingMoveSjRunnable?.let(mainHandler::removeCallbacks)

        val safeAttempt = attempt.coerceIn(1, maxMoveSjOcrAttempts)
        val delayMs = if (safeAttempt == 1) moveSjReadDelayMs else moveSjRetryDelayMs
        val runnable =
            Runnable {
                pendingMoveSjRunnable = null
                logLockscreenMessage(
                    "movesj_ocr_delayed_processing",
                    extra =
                        mapOf(
                        "displayId" to displayId,
                        "attempt" to safeAttempt,
                        "sourceAppKey" to sourceAppKey,
                    ),
                )
                requestMoveSjOcr(displayId, safeAttempt, sourceAppKey)
            }

        pendingMoveSjRunnable = runnable
        mainHandler.postDelayed(runnable, delayMs)
    }

    private fun scheduleNinetyNineProcessing(
        packageName: String,
        displayId: Int,
        attempt: Int = 1,
    ) {
        pendingNinetyNineRunnable?.let(mainHandler::removeCallbacks)

        val safeAttempt = attempt.coerceIn(1, maxNinetyNineOcrAttempts)
        val delayMs = if (safeAttempt == 1) ninetyNineReadDelayMs else ninetyNineRetryDelayMs
        val runnable =
            Runnable {
                pendingNinetyNineRunnable = null
                logLockscreenMessage(
                    "99_ocr_delayed_processing",
                    extra =
                        mapOf(
                            "eventPackage" to packageName,
                            "displayId" to displayId,
                            "attempt" to safeAttempt,
                        ),
                )
                requestNinetyNineOcr(displayId, safeAttempt)
            }

        pendingNinetyNineRunnable = runnable
        mainHandler.postDelayed(runnable, delayMs)
    }

    private fun scheduleUberProcessing(
        packageName: String,
        displayId: Int,
        attempt: Int = 1,
    ) {
        pendingUberRunnable?.let(mainHandler::removeCallbacks)

        val safeAttempt = attempt.coerceIn(1, maxUberOcrAttempts)
        val delayMs = if (safeAttempt == 1) uberReadDelayMs else uberRetryDelayMs
        val runnable =
            Runnable {
                pendingUberRunnable = null
                logLockscreenMessage(
                    "uber_ocr_delayed_processing",
                    extra =
                        mapOf(
                            "eventPackage" to packageName,
                            "displayId" to displayId,
                            "attempt" to safeAttempt,
                        ),
                )
                requestUberOcr(displayId, safeAttempt)
            }

        pendingUberRunnable = runnable
        mainHandler.postDelayed(runnable, delayMs)
    }

    private fun processOffer(
        offerData: Map<String, Any>,
        lines: List<String>? = null,
        source: String? = null,
    ) {
        if (offerData.isEmpty()) {
            logLockscreenMessage("process_offer_empty_payload")
            return
        }
        if (!SettingsManager.shouldShowTrafficLight()) {
            logLockscreenMessage("process_offer_traffic_light_disabled")
            return
        }
        if (!isMeaningfulOffer(offerData)) {
            logLockscreenMessage("process_offer_not_meaningful", extra = offerLogSummary(offerData))
            return
        }

        val signature = buildOfferSignature(offerData)
        val appKey = resolveOfferAppKey(offerData)
        if (appKey == "MoveSj" && !hasValidPassengerName(offerData)) {
            logLockscreenMessage("process_offer_invalid_passenger", extra = offerLogSummary(offerData))
            return
        }
        if (appKey == "MoveSj" && !rideOfferDuplicateGuard.hasReliableMoveSjOfferData(offerData)) {
            logLockscreenMessage("process_offer_unreliable_movesj_data", extra = offerLogSummary(offerData))
            return
        }

        val moveSjCoreSignature = buildMoveSjCoreSignature(offerData)
        val passengerRouteSignature = buildPassengerRouteSignature(offerData)
        val isWithinDuplicateWindow =
            lastAcceptedOfferAtElapsed > 0L &&
                SystemClock.elapsedRealtime() - lastAcceptedOfferAtElapsed < duplicateOfferWindowMs
        val recentDuplicateReason =
            rideOfferDuplicateGuard.recentDuplicateReason(
                offerData = offerData,
                nowElapsed = SystemClock.elapsedRealtime(),
            )
        debugLog("MoveSj processOffer signature=$signature summary=${offerLogSummary(offerData)}")
        if (
            recentDuplicateReason != null ||
            (
                isWithinDuplicateWindow &&
                (
                    isDuplicateOffer(signature) ||
                        isDuplicatePassengerRouteOffer(passengerRouteSignature) ||
                        (appKey == "MoveSj" && isDuplicateMoveSjCoreOffer(moveSjCoreSignature))
                )
            )
        ) {
            diagnostics.record(source ?: appKey, "duplicate")
            debugLog("MoveSj oferta ignorada por assinatura duplicada.")
            logLockscreenMessage(
                "process_offer_duplicate_signature",
                extra = offerLogSummary(offerData) + mapOf("reason" to (recentDuplicateReason ?: "exact_signature")),
            )
            return
        }

        val detectedOfferData =
            offerData + mapOf("detected_at_epoch_ms" to System.currentTimeMillis())

        lastOfferData = detectedOfferData
        lastAcceptedOfferSignature = signature
        if (appKey == "MoveSj") {
            lastAcceptedMoveSjCoreSignature = moveSjCoreSignature
        }
        lastAcceptedPassengerRouteSignature = passengerRouteSignature
        lastAcceptedOfferAtElapsed = SystemClock.elapsedRealtime()
        rideOfferDuplicateGuard.rememberAcceptedOffer(
            offerData = detectedOfferData,
            acceptedAtElapsed = lastAcceptedOfferAtElapsed,
        )

        pendingOverlayRunnable?.let(mainHandler::removeCallbacks)
        pendingOverlayRunnable =
            Runnable {
                logLockscreenMessage("overlay_show_attempt", extra = offerLogSummary(offerData))
                runCatching {
                    floatingOverlay?.let {
                        it.show(offerData)
                        diagnostics.record(source ?: appKey, "card")
                    } ?: diagnostics.record(source ?: appKey, "card_failure")
                }.onFailure { error ->
                    diagnostics.record(source ?: appKey, "card_failure")
                    logLockscreenMessage(
                        "overlay_show_failure",
                        extra = mapOf("message" to (error.message ?: error::class.java.simpleName)),
                    )
                }
                pendingOverlayRunnable = null
            }.also { runnable ->
                mainHandler.postDelayed(runnable, overlayDisplayDelayMs)
            }

        rideOfferNotificationDispatcher?.show(detectedOfferData)
        val fromPhotos = source == "GooglePhotos"
        notifyFlutter(detectedOfferData, lines, fromPhotos)
    }

    private fun offerLogSummary(offerData: Map<String, Any>): Map<String, Any?> {
        return mapOf(
            "app" to (offerData["platform_name"] ?: offerData["app"]),
            "valor" to offerData["valor_bruto"],
            "km" to offerData["km_total"],
            "min" to offerData["minutos_total"],
            "passageiro" to compactLogText(offerData["passenger_name"]?.toString()),
            "origem" to compactLogText(offerData["origin_address"]?.toString(), maxLength = 90),
            "destino" to compactLogText(offerData["destination_address"]?.toString(), maxLength = 90),
        )
    }

    private fun isSupportedRidePackage(packageName: String): Boolean {
        return isNinetyNineContext(packageName) ||
            isUberContext(packageName) ||
            packageName == moveSjDriverPackage ||
            packageName == meLevaSjDriverPackage ||
            packageName == googlePhotosPackage
    }

    private fun isUberPackage(packageName: String): Boolean {
        return uberDriverPackages.contains(packageName)
    }

    private fun isUberContext(packageName: String): Boolean {
        return isUberPackage(packageName)
    }

    private fun isNinetyNinePackage(packageName: String): Boolean {
        return ninetyNineDriverPackages.contains(packageName)
    }

    private fun isNinetyNineContext(packageName: String): Boolean {
        return isNinetyNinePackage(packageName)
    }

    private fun isRelevantMonitoredPackage(packageName: String): Boolean {
        return when {
            packageName == moveSjDriverPackage -> SettingsManager.isMonitoredAppEnabled("MoveSj")
            packageName == meLevaSjDriverPackage -> SettingsManager.isMonitoredAppEnabled("MeLevaSJ")
            packageName == googlePhotosPackage -> SettingsManager.isMonitoredAppEnabled("GooglePhotos")
            isNinetyNineContext(packageName) -> SettingsManager.isMonitoredAppEnabled("99")
            isUberContext(packageName) -> SettingsManager.isMonitoredAppEnabled("Uber")
            else -> false
        }
    }

    private fun shouldThrottle(packageName: String): Boolean {
        val now = SystemClock.elapsedRealtime()
        val shouldSkip =
            packageName == lastProcessedPackage &&
                now - lastProcessedAtElapsed < minimumProcessingIntervalMs

        if (!shouldSkip) {
            lastProcessedPackage = packageName
            lastProcessedAtElapsed = now
        }

        return shouldSkip
    }

    private fun isMeaningfulOffer(offerData: Map<String, Any>): Boolean {
        val priceText = offerData["valor_bruto"]?.toString().orEmpty()
        val priceValue =
            priceText.replace(Regex("[^0-9,]"), "")
                .replace(",", ".")
                .toDoubleOrNull() ?: 0.0
        val kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val minTotal = (offerData["minutos_total"] as? Number)?.toInt() ?: 0

        return priceValue > 0.0 && (kmTotal > 0.0 || minTotal > 0)
    }

    private fun buildOfferSignature(offerData: Map<String, Any>?): String {
        if (offerData == null) {
            return ""
        }

        return listOf(
            offerData["app"]?.toString().orEmpty(),
            offerData["valor_bruto"]?.toString().orEmpty(),
            offerData["km_total"]?.toString().orEmpty(),
            offerData["minutos_total"]?.toString().orEmpty(),
            offerData["passenger_name"]?.toString().orEmpty(),
            offerData["origin_address"]?.toString().orEmpty(),
            offerData["destination_address"]?.toString().orEmpty(),
        ).joinToString("|")
    }

    private fun isDuplicateOffer(signature: String): Boolean {
        if (signature.isBlank() || lastAcceptedOfferSignature.isBlank()) {
            return false
        }

        return signature == lastAcceptedOfferSignature
    }

    private fun isDuplicateMoveSjCoreOffer(coreSignature: String): Boolean {
        if (coreSignature.isBlank() || lastAcceptedMoveSjCoreSignature.isBlank()) {
            return false
        }

        return coreSignature == lastAcceptedMoveSjCoreSignature
    }

    private fun isDuplicatePassengerRouteOffer(passengerRouteSignature: String): Boolean {
        if (
            passengerRouteSignature.isBlank() ||
                lastAcceptedPassengerRouteSignature.isBlank()
        ) {
            return false
        }

        return passengerRouteSignature == lastAcceptedPassengerRouteSignature
    }

    private fun resolveAppKey(packageName: String): String? {
        return when {
            packageName == moveSjDriverPackage -> "MoveSj"
            packageName == meLevaSjDriverPackage -> "MeLevaSJ"
            packageName == googlePhotosPackage -> "GooglePhotos"
            isNinetyNineContext(packageName) -> "99"
            isUberContext(packageName) -> "Uber"
            else -> null
        }
    }

    private fun resolveOfferAppKey(offerData: Map<String, Any>): String? {
        val appValue =
            offerData["platform_name"]?.toString()?.takeIf { it.isNotBlank() }
                ?: offerData["app"]?.toString()?.takeIf { it.isNotBlank() }
                ?: return null

        return when {
            appValue.equals("MoveSj", ignoreCase = true) -> "MoveSj"
            appValue.equals("MeLevaSJ", ignoreCase = true) -> "MeLevaSJ"
            appValue.equals("GooglePhotos", ignoreCase = true) -> "GooglePhotos"
            appValue.equals("Uber", ignoreCase = true) -> "Uber"
            appValue.contains("99", ignoreCase = true) -> "99"
            else -> appValue
        }
    }

    private fun buildMoveSjCoreSignature(offerData: Map<String, Any>): String {
        return listOf(
            normalizeFingerprintValue(resolveOfferAppKey(offerData)),
            normalizeFingerprintValue(offerData["valor_bruto"]?.toString()),
            normalizeFingerprintValue(offerData["km_total"]?.toString()),
            normalizeFingerprintValue(offerData["minutos_total"]?.toString()),
            normalizeFingerprintValue(offerData["origin_address"]?.toString()),
            normalizeFingerprintValue(offerData["destination_address"]?.toString()),
        ).joinToString("|")
    }

    private fun buildPassengerRouteSignature(offerData: Map<String, Any>): String {
        val passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString())
        val originAddress = normalizeFingerprintValue(offerData["origin_address"]?.toString())
        val destinationAddress =
            normalizeFingerprintValue(offerData["destination_address"]?.toString())

        if (passengerName.isBlank() || (originAddress.isBlank() && destinationAddress.isBlank())) {
            return ""
        }

        return listOf(
            normalizeFingerprintValue(resolveOfferAppKey(offerData)),
            passengerName,
            originAddress,
            destinationAddress,
        ).joinToString("|")
    }

    private fun hasValidPassengerName(offerData: Map<String, Any>): Boolean {
        val passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString())
        if (passengerName.isBlank()) {
            return false
        }

        val appKey = normalizeFingerprintValue(resolveOfferAppKey(offerData))
        val blockedValues =
            setOf(
                "app",
                "cliente",
                "clientenaoinformado",
                "corrida",
                "direcao",
                "direcaofinanceira",
                "move",
                "movesj",
                "motorista",
                "passageiro",
            )

        return passengerName !in blockedValues && passengerName != appKey
    }

    private fun normalizeFingerprintValue(value: String?): String {
        if (value.isNullOrBlank()) {
            return ""
        }

        val normalized =
            Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
                .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")

        return normalized.lowercase().replace(" ", "")
    }

    private fun normalizedText(value: String?): String {
        if (value.isNullOrBlank()) {
            return ""
        }

        val normalized =
            Normalizer.normalize(value, Normalizer.Form.NFD)
                .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")

        return normalized.lowercase()
    }

    private fun compactLogText(
        value: String?,
        maxLength: Int = 60,
    ): String {
        val compacted = value.orEmpty().replace(Regex("\\s+"), " ").trim()
        if (compacted.length <= maxLength) {
            return compacted
        }

        return compacted.take(maxLength - 3) + "..."
    }

    private fun isExpiredRideRequestOcrText(
        rawText: String,
        lines: List<String>,
    ): Boolean {
        val normalizedScreenText = normalizedText(
            listOf(rawText, lines.joinToString(" ")).joinToString(" "),
        )

        return normalizedScreenText.contains("infelizmente o tempo para aceitar") &&
            normalizedScreenText.contains("solicitacao expirou")
    }

    private fun requestMoveSjOcr(
        displayId: Int,
        attempt: Int = 1,
        sourceAppKey: String = "MoveSj",
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            logLockscreenMessage("ocr_skip_sdk_too_old")
            return
        }

        if (ocrInFlight) {
            queuePendingMoveSjOcr(displayId, attempt, sourceAppKey)
            return
        }

        val now = SystemClock.elapsedRealtime()
        if (attempt == 1 && now - lastOcrAtElapsed < minimumMoveSjOcrIntervalMs) {
            logLockscreenMessage(
                "ocr_skip_cooldown",
                extra =
                    mapOf(
                        "source" to sourceAppKey,
                        "elapsedSinceLastOcrMs" to (now - lastOcrAtElapsed),
                    ),
            )
            return
        }

        lastOcrAtElapsed = now
        val ocrToken =
            beginOcrRequest(
                extra =
                    mapOf(
                        "source" to sourceAppKey,
                        "displayId" to displayId,
                        "attempt" to attempt,
                    ),
            )

        val screenshotDisplayId = if (displayId >= 0) displayId else Display.DEFAULT_DISPLAY

        try {
            takeScreenshot(
                screenshotDisplayId,
                ocrExecutor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(screenshot: ScreenshotResult) {
                        logLockscreenMessage(
                            "ocr_screenshot_success",
                            extra = mapOf("ocrToken" to ocrToken, "source" to sourceAppKey),
                        )
                        val bitmap = screenshotToBitmap(screenshot)
                        if (bitmap == null) {
                            logLockscreenMessage(
                                "ocr_bitmap_null",
                                extra = mapOf("ocrToken" to ocrToken, "source" to sourceAppKey),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_bitmap_null")
                            scheduleMoveSjRetry(displayId, attempt, "bitmap_null", sourceAppKey)
                            return
                        }

                        runCatching {
                            runMoveSjOcr(
                                bitmap = bitmap,
                                displayId = displayId,
                                attempt = attempt,
                                ocrToken = ocrToken,
                                sourceAppKey = sourceAppKey,
                            )
                        }.onFailure { error ->
                            runCatching { bitmap.recycle() }
                            logLockscreenMessage(
                                "ocr_start_failure",
                                extra =
                                    mapOf(
                                        "ocrToken" to ocrToken,
                                        "source" to sourceAppKey,
                                        "message" to (error.message ?: error::class.java.simpleName),
                                    ),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_start_failure")
                            scheduleMoveSjRetry(displayId, attempt, "start_failure", sourceAppKey)
                        }
                    }

                    override fun onFailure(errorCode: Int) {
                        logLockscreenMessage(
                            "ocr_screenshot_failure",
                            extra =
                                mapOf(
                                    "ocrToken" to ocrToken,
                                    "source" to sourceAppKey,
                                    "errorCode" to errorCode,
                                ),
                        )
                        finishOcrRequest(ocrToken, "ocr_request_finished_screenshot_failure")
                        scheduleMoveSjRetry(displayId, attempt, "screenshot_failure", sourceAppKey)
                    }
                },
            )
        } catch (error: Throwable) {
            logLockscreenMessage(
                "ocr_screenshot_request_throw",
                extra =
                    mapOf(
                        "ocrToken" to ocrToken,
                        "source" to sourceAppKey,
                        "message" to (error.message ?: error::class.java.simpleName),
                    ),
            )
            finishOcrRequest(ocrToken, "ocr_request_finished_request_throw")
            scheduleMoveSjRetry(displayId, attempt, "request_throw", sourceAppKey)
        }
    }

    private fun requestNinetyNineOcr(
        displayId: Int,
        attempt: Int = 1,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            logLockscreenMessage("ocr_skip_sdk_too_old")
            return
        }

        if (ocrInFlight) {
            logLockscreenMessage(
                "ocr_skip_in_flight",
                extra = mapOf("source" to "99", "attempt" to attempt),
            )
            if (attempt < maxNinetyNineOcrAttempts) {
                scheduleNinetyNineProcessing("99", displayId, attempt + 1)
            }
            return
        }

        val now = SystemClock.elapsedRealtime()
        if (now - lastOcrAtElapsed < minimumOcrIntervalMs) {
            logLockscreenMessage(
                "ocr_skip_cooldown",
                extra =
                    mapOf(
                        "source" to "99",
                        "elapsedSinceLastOcrMs" to (now - lastOcrAtElapsed),
                    ),
            )
            return
        }

        lastOcrAtElapsed = now
        val ocrToken =
            beginOcrRequest(
                extra =
                    mapOf(
                        "source" to "99",
                        "displayId" to displayId,
                        "attempt" to attempt,
                    ),
            )

        val screenshotDisplayId = if (displayId >= 0) displayId else Display.DEFAULT_DISPLAY

        try {
            takeScreenshot(
                screenshotDisplayId,
                ocrExecutor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(screenshot: ScreenshotResult) {
                        logLockscreenMessage(
                            "ocr_screenshot_success",
                            extra = mapOf("ocrToken" to ocrToken, "source" to "99"),
                        )
                        val bitmap = screenshotToBitmap(screenshot)
                        if (bitmap == null) {
                            logLockscreenMessage(
                                "ocr_bitmap_null",
                                extra = mapOf("ocrToken" to ocrToken, "source" to "99"),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_bitmap_null")
                            return
                        }

                        val start = OcrStart()
                        runCatching {
                            runNinetyNineOcr(bitmap, ocrToken, displayId, attempt, start)
                        }.onFailure { error ->
                            diagnostics.failure("99", start.phase, error)
                            start.releaseOnFailure()
                            runCatching { bitmap.recycle() }
                            logLockscreenMessage(
                                "ocr_start_failure",
                                extra =
                                    mapOf(
                                        "ocrToken" to ocrToken,
                                        "source" to "99",
                                        "message" to (error.message ?: error::class.java.simpleName),
                                    ),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_start_failure")
                        }
                    }

                    override fun onFailure(errorCode: Int) {
                        logLockscreenMessage(
                            "ocr_screenshot_failure",
                            extra =
                                mapOf(
                                    "ocrToken" to ocrToken,
                                    "source" to "99",
                                    "errorCode" to errorCode,
                                ),
                        )
                        finishOcrRequest(ocrToken, "ocr_request_finished_screenshot_failure")
                    }
                },
            )
        } catch (error: Throwable) {
            logLockscreenMessage(
                "ocr_screenshot_request_throw",
                extra =
                    mapOf(
                        "ocrToken" to ocrToken,
                        "source" to "99",
                        "message" to (error.message ?: error::class.java.simpleName),
                    ),
            )
            finishOcrRequest(ocrToken, "ocr_request_finished_request_throw")
        }
    }

    private fun requestUberOcr(
        displayId: Int,
        attempt: Int = 1,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            logLockscreenMessage("ocr_skip_sdk_too_old")
            return
        }

        if (ocrInFlight) {
            logLockscreenMessage(
                "ocr_skip_in_flight",
                extra = mapOf("source" to "Uber", "attempt" to attempt),
            )
            if (attempt < maxUberOcrAttempts) {
                scheduleUberProcessing("Uber", displayId, attempt + 1)
            }
            return
        }

        val now = SystemClock.elapsedRealtime()
        if (now - lastOcrAtElapsed < minimumOcrIntervalMs) {
            logLockscreenMessage(
                "ocr_skip_cooldown",
                extra =
                    mapOf(
                        "source" to "Uber",
                        "elapsedSinceLastOcrMs" to (now - lastOcrAtElapsed),
                    ),
            )
            return
        }

        lastOcrAtElapsed = now
        val ocrToken =
            beginOcrRequest(
                extra =
                    mapOf(
                        "source" to "Uber",
                        "displayId" to displayId,
                        "attempt" to attempt,
                    ),
            )

        val screenshotDisplayId = if (displayId >= 0) displayId else Display.DEFAULT_DISPLAY

        try {
            takeScreenshot(
                screenshotDisplayId,
                ocrExecutor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(screenshot: ScreenshotResult) {
                        logLockscreenMessage(
                            "ocr_screenshot_success",
                            extra = mapOf("ocrToken" to ocrToken, "source" to "Uber"),
                        )
                        val bitmap = screenshotToBitmap(screenshot)
                        if (bitmap == null) {
                            logLockscreenMessage(
                                "ocr_bitmap_null",
                                extra = mapOf("ocrToken" to ocrToken, "source" to "Uber"),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_bitmap_null")
                            return
                        }

                        val start = OcrStart()
                        runCatching {
                            runUberOcr(bitmap, ocrToken, displayId, attempt, start)
                        }.onFailure { error ->
                            diagnostics.failure("Uber", start.phase, error)
                            start.releaseOnFailure()
                            runCatching { bitmap.recycle() }
                            logLockscreenMessage(
                                "ocr_start_failure",
                                extra =
                                    mapOf(
                                        "ocrToken" to ocrToken,
                                        "source" to "Uber",
                                        "message" to (error.message ?: error::class.java.simpleName),
                                    ),
                            )
                            finishOcrRequest(ocrToken, "ocr_request_finished_start_failure")
                        }
                    }

                    override fun onFailure(errorCode: Int) {
                        logLockscreenMessage(
                            "ocr_screenshot_failure",
                            extra =
                                mapOf(
                                    "ocrToken" to ocrToken,
                                    "source" to "Uber",
                                    "errorCode" to errorCode,
                                ),
                        )
                        finishOcrRequest(ocrToken, "ocr_request_finished_screenshot_failure")
                    }
                },
            )
        } catch (error: Throwable) {
            logLockscreenMessage(
                "ocr_screenshot_request_throw",
                extra =
                    mapOf(
                        "ocrToken" to ocrToken,
                        "source" to "Uber",
                        "message" to (error.message ?: error::class.java.simpleName),
                    ),
            )
            finishOcrRequest(ocrToken, "ocr_request_finished_request_throw")
        }
    }

    private fun beginOcrRequest(extra: Map<String, Any?>): Int {
        activeOcrToken += 1
        val ocrToken = activeOcrToken
        ocrInFlight = true

        ocrWatchdogRunnable?.let(mainHandler::removeCallbacks)
        ocrWatchdogRunnable =
            Runnable {
                if (ocrInFlight && activeOcrToken == ocrToken) {
                    logLockscreenMessage(
                        "ocr_watchdog_timeout",
                        extra = extra + mapOf("ocrToken" to ocrToken),
                    )
                    ocrInFlight = false
                    ocrWatchdogRunnable = null
                    dispatchPendingMoveSjOcrIfNeeded("ocr_watchdog_timeout")
                }
            }.also { runnable ->
                mainHandler.postDelayed(runnable, ocrWatchdogTimeoutMs)
            }

        logLockscreenMessage(
            "ocr_request_start",
            extra = extra + mapOf("ocrToken" to ocrToken),
        )
        return ocrToken
    }

    private fun finishOcrRequest(
        ocrToken: Int,
        stage: String,
        extra: Map<String, Any?> = emptyMap(),
        dispatchPendingMoveSj: Boolean = false,
    ) {
        if (ocrToken != activeOcrToken) {
            logLockscreenMessage(
                "ocr_request_stale_finish",
                extra = extra + mapOf("ocrToken" to ocrToken, "activeOcrToken" to activeOcrToken),
            )
            return
        }

        ocrWatchdogRunnable?.let(mainHandler::removeCallbacks)
        ocrWatchdogRunnable = null
        ocrInFlight = false
        logLockscreenMessage(stage, extra = extra + mapOf("ocrToken" to ocrToken))
        if (dispatchPendingMoveSj) {
            mainHandler.post {
                if (!ocrInFlight) {
                    dispatchPendingMoveSjOcrIfNeeded(stage)
                }
            }
        }
    }

    private fun queuePendingMoveSjOcr(
        displayId: Int,
        attempt: Int,
        sourceAppKey: String,
    ) {
        val previous = pendingMoveSjOcrRequest
        val safeAttempt = attempt.coerceIn(1, maxMoveSjOcrAttempts)
        pendingMoveSjOcrRequest =
            PendingMoveSjOcrRequest(
                displayId = displayId,
                attempt = safeAttempt,
                sourceAppKey = sourceAppKey,
            )
        pendingMoveSjRunnable?.let(mainHandler::removeCallbacks)
        pendingMoveSjRunnable = null

        logLockscreenMessage(
            "movesj_ocr_coalesced_in_flight",
            extra =
                mapOf(
                    "displayId" to displayId,
                    "attempt" to safeAttempt,
                    "sourceAppKey" to sourceAppKey,
                    "replacedPending" to (previous != null),
                    "activeOcrToken" to activeOcrToken,
                ),
        )
    }

    private fun dispatchPendingMoveSjOcrIfNeeded(trigger: String) {
        val pending = pendingMoveSjOcrRequest ?: return
        pendingMoveSjOcrRequest = null

        logLockscreenMessage(
            "movesj_ocr_pending_dispatch",
            extra =
                mapOf(
                    "trigger" to trigger,
                    "displayId" to pending.displayId,
                    "attempt" to pending.attempt,
                    "sourceAppKey" to pending.sourceAppKey,
                ),
        )
        scheduleMoveSjOcrProcessing(
            displayId = pending.displayId,
            attempt = pending.attempt,
            sourceAppKey = pending.sourceAppKey,
        )
    }

    private fun scheduleMoveSjRetry(
        displayId: Int,
        attempt: Int,
        reason: String,
        sourceAppKey: String = "MoveSj",
        extra: Map<String, Any?> = emptyMap(),
    ) {
        if (sourceAppKey == "GooglePhotos") {
            if (attempt < maxPhotoAttempts) {
                runOnMain {
                    if (pendingPhotoRunnable == null && canReadPhotos()) schedulePhotoRead(displayId, attempt + 1)
                }
            }
            return
        }
        if (attempt >= maxMoveSjOcrAttempts) {
            logLockscreenMessage(
                "movesj_ocr_retry_exhausted",
                extra = extra + mapOf("attempt" to attempt, "reason" to reason),
            )
            return
        }
        if (!SettingsManager.shouldKeepRuntimeActive() || !SettingsManager.shouldShowTrafficLight()) {
            logLockscreenMessage(
                "movesj_ocr_retry_runtime_inactive",
                extra = extra + mapOf("attempt" to attempt, "reason" to reason),
            )
            return
        }

        logLockscreenMessage(
            "movesj_ocr_retry_scheduled",
            extra =
                extra +
            mapOf(
                "attempt" to attempt,
                "nextAttempt" to (attempt + 1),
                "reason" to reason,
                "sourceAppKey" to sourceAppKey,
            ),
        )
        scheduleMoveSjOcrProcessing(displayId, attempt + 1, sourceAppKey)
    }

    private fun shouldRetryMoveSjParse(
        lines: List<String>,
        attempt: Int,
    ): Boolean {
        if (attempt >= maxMoveSjOcrAttempts) {
            return false
        }

        val normalized = lines.joinToString(" ") { normalizedText(it) }
        val hasPrice = normalized.contains("r$") || normalized.contains("rs ")
        val hasAction = normalized.contains("aceitar") || normalized.contains("recusar")
        val hasMoveSjMarker = normalized.contains("move") || normalized.contains("movesj")
        val hasMetric = normalized.contains("km") || normalized.contains("min")

        return hasPrice || hasAction || (hasMoveSjMarker && hasMetric)
    }

    private fun logMoveSjOcrSnapshot(
        ocrToken: Int,
        sourceAppKey: String,
        attempt: Int,
        ocrLines: List<MoveSjParser.OcrLine>,
    ) {
        val lines = ocrLines.map { it.text }
        logLockscreenMessage(
            "movesj_ocr_snapshot",
            extra =
                mapOf(
                    "ocrToken" to ocrToken,
                    "source" to sourceAppKey,
                    "attempt" to attempt,
                    "lineCount" to lines.size,
                    "signals" to moveSjOcrSignals(lines),
                    "relevantLines" to formatRelevantMoveSjOcrLines(ocrLines),
                ),
        )
    }

    private fun moveSjOcrSignals(lines: List<String>): String {
        val normalized = lines.joinToString(" ") { normalizedText(it) }
        return listOf(
            "price=${normalized.contains("r$") || normalized.contains("rs ")}",
            "km=${normalized.contains("km")}",
            "min=${normalized.contains("min")}",
            "accept=${normalized.contains("aceitar")}",
            "refuse=${normalized.contains("recusar")}",
            "move=${normalized.contains("move")}",
        ).joinToString(",")
    }

    private fun formatRelevantMoveSjOcrLines(ocrLines: List<MoveSjParser.OcrLine>): String {
        val relevantLines =
            ocrLines
                .filter { line -> isRelevantMoveSjDiagnosticLine(line.text) }
                .sortedWith(compareBy<MoveSjParser.OcrLine> { it.top }.thenBy { it.left })
                .take(32)

        val linesToLog =
            if (relevantLines.isNotEmpty()) {
                relevantLines
            } else {
                ocrLines
                    .sortedWith(compareBy<MoveSjParser.OcrLine> { it.top }.thenBy { it.left })
                    .take(20)
            }

        return linesToLog.joinToString(" | ") { line ->
            "[${line.left},${line.top},${line.right},${line.bottom}] ${compactLogText(line.text, maxLength = 70)}"
        }
    }

    private fun isRelevantMoveSjDiagnosticLine(text: String): Boolean {
        val normalized = normalizedText(text)
        return normalized.contains("move") ||
            normalized.contains("r$") ||
            normalized.contains("rs ") ||
            normalized.contains("km") ||
            normalized.contains("min") ||
            normalized.contains("aceitar") ||
            normalized.contains("recusar") ||
            normalized.contains("motorista") ||
            normalized.contains("brasil") ||
            normalized.contains("cep") ||
            normalized.contains("avenida") ||
            normalized.contains("rua") ||
            normalized.contains("av.") ||
            normalized.contains("r.") ||
            normalized.contains("independente") ||
            normalized.contains("apac") ||
            normalized.contains("bahamas")
    }

    private fun shouldRetryNinetyNineParse(
        lines: List<String>,
        attempt: Int,
    ): Boolean {
        if (attempt >= maxNinetyNineOcrAttempts) {
            return false
        }

        val normalized = lines.joinToString(" ").lowercase()
        return normalized.contains("r$") ||
            normalized.contains("perfil") ||
            normalized.contains("passageiro") ||
            normalized.contains("dinheiro") ||
            normalized.contains("pix") ||
            normalized.contains("cart") ||
            normalized.contains("km") ||
            normalized.contains("min")
    }

    private fun shouldRetryUberParse(
        lines: List<String>,
        attempt: Int,
    ): Boolean {
        if (attempt >= maxUberOcrAttempts) {
            return false
        }

        val normalized = lines.joinToString(" ").lowercase()
        return normalized.contains("uber") ||
            normalized.contains("r$") ||
            normalized.contains("aceitar") ||
            normalized.contains("km") ||
            normalized.contains("min")
    }

    private fun processSelectedPhoto(uri: android.net.Uri, result: MethodChannel.Result) {
        cancelPhotoRead()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success("A seleção de prints exige Android 9 ou superior.")
            return
        }
        if (ocrInFlight) {
            result.success("Leitura em andamento. Aguarde um instante e tente novamente.")
            return
        }
        val token = beginOcrRequest(mapOf("source" to "GooglePhotos"))
        diagnostics.photoStatus = "Abrindo imagem selecionada"
        ocrExecutor.execute {
            var bitmap: Bitmap? = null
            try {
                val source = android.graphics.ImageDecoder.createSource(contentResolver, uri)
                val decoded = android.graphics.ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                    decoder.allocator = android.graphics.ImageDecoder.ALLOCATOR_SOFTWARE
                    val longest = maxOf(info.size.width, info.size.height)
                    if (longest > 2560) {
                        decoder.setTargetSize(
                            (info.size.width * 2560L / longest).toInt().coerceAtLeast(1),
                            (info.size.height * 2560L / longest).toInt().coerceAtLeast(1),
                        )
                    }
                }
                bitmap = decoded
                check(canReadPhotos() && activeOcrToken == token)
                diagnostics.record("GooglePhotos", "ocr_screenshot_success")
                // Last attempt prevents a retry from capturing the settings screen.
                runMoveSjOcr(decoded, Display.DEFAULT_DISPLAY, maxPhotoAttempts, token, "GooglePhotos")
                result.success("Print enviado ao leitor. Confira o diagnóstico.")
            } catch (_: Exception) {
                bitmap?.recycle()
                diagnostics.photoStatus = "Não foi possível abrir a imagem"
                diagnostics.record("GooglePhotos", "ocr_start_failure")
                finishOcrRequest(token, "photo_decode_failure", dispatchPendingMoveSj = true)
                result.success("Não foi possível abrir a imagem selecionada.")
            }
        }
    }

    private fun runMoveSjOcr(
        bitmap: Bitmap,
        displayId: Int,
        attempt: Int,
        ocrToken: Int,
        sourceAppKey: String,
    ) {
        // Retry small Photos screenshots at a different scale, including selected files.
        val boost = sourceAppKey == "GooglePhotos" && attempt > 1 &&
            bitmap.width <= 800 && bitmap.height <= 1700
        val input = if (boost) {
            Bitmap.createScaledBitmap(bitmap, bitmap.width * 2, bitmap.height * 2, true)
        } else bitmap
        try {
            recognizeScreen(input, displayId, attempt, ocrToken, sourceAppKey)
        } catch (error: Throwable) {
            if (input !== bitmap) input.recycle()
            throw error
        }
        if (input !== bitmap) bitmap.recycle()
    }

    private fun recognizeScreen(
        bitmap: Bitmap,
        displayId: Int,
        attempt: Int,
        ocrToken: Int,
        sourceAppKey: String,
    ) {
        val image = InputImage.fromBitmap(bitmap, 0)
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

        recognizer
            .process(image)
            .addOnSuccessListener(ocrExecutor) { visionText ->
                runCatching {
                    val ocrLines =
                        visionText.textBlocks
                            .flatMap { block -> block.lines }
                            .sortedWith(
                                compareBy(
                                    { line -> line.boundingBox?.top ?: Int.MAX_VALUE },
                                    { line -> line.boundingBox?.left ?: Int.MAX_VALUE },
                                ),
                            )
                            .mapNotNull { line ->
                                val text = line.text.trim()
                                val box = line.boundingBox
                                if (text.isEmpty() || box == null) {
                                    null
                                } else {
                                    MoveSjParser.OcrLine(
                                        text = text,
                                        left = box.left,
                                        top = box.top,
                                        right = box.right,
                                        bottom = box.bottom,
                                    )
                                }
                            }
                    val lines = ocrLines.map { it.text }
                    if (sourceAppKey == "GooglePhotos") {
                        diagnostics.record(sourceAppKey, if (lines.isEmpty()) "empty" else "text")
                        if (!canReadPhotos() || isExpiredRideRequestOcrText(visionText.text, lines)) return@runCatching
                        val reading = photosReader.read(ocrLines)
                        val offer = reading.offer
                        diagnostics.photoStatus = reading.status
                        val navigation = offer == null && observeNavigation(sourceAppKey, visionText, bitmap.height)
                        runOnMain {
                            if (!canReadPhotos()) return@runOnMain
                            if (offer == null) {
                                if (!navigation) {
                                    scheduleMoveSjRetry(displayId, attempt, "photo_not_recognized", sourceAppKey)
                                }
                                return@runOnMain
                            }
                            diagnostics.photoOffer(offer["platform_name"].toString())
                            if (offer["platform_name"] == "MeLevaSJ") {
                                enrichRouteIfNeededAndProcess(offer, displayId, attempt, ocrToken)
                            } else {
                                processOffer(offer, reading.lines, sourceAppKey)
                            }
                        }
                        return@runCatching
                    }
                    logMoveSjOcrSnapshot(
                        ocrToken = ocrToken,
                        sourceAppKey = sourceAppKey,
                        attempt = attempt,
                        ocrLines = ocrLines,
                    )

                    if (isExpiredRideRequestOcrText(visionText.text, lines)) {
                        runOnMain { stopRideOfferPresentation() }
                        logLockscreenMessage(
                            "ocr_expired_ride_request_dialog",
                            extra = mapOf("ocrToken" to ocrToken, "source" to "MoveSj"),
                        )
                        return@runCatching
                    }

                    val offerData =
                        when (sourceAppKey) {
                            "MeLevaSJ" ->
                                meLevaSjParser.parsePositionedOcrOffer(visionText.text, ocrLines)
                            else ->
                                moveSjParser.parsePositionedOcrOffer(visionText.text, ocrLines)
                        }
                    logLockscreenMessage(
                        "ocr_result",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to sourceAppKey,
                                "attempt" to attempt,
                                "lineCount" to lines.size,
                                "parsedOffer" to (offerData != null),
                            ),
                    )
                    if (offerData != null) {
                        logLockscreenMessage(
                            "ocr_offer_parsed",
                            extra =
                                offerLogSummary(offerData) +
                                    mapOf(
                                        "ocrToken" to ocrToken,
                                        "attempt" to attempt,
                                    ),
                        )
                        runOnMain {
                            enrichRouteIfNeededAndProcess(offerData, displayId, attempt, ocrToken)
                        }
                    } else if (shouldRetryMoveSjParse(lines, attempt)) {
                        logLockscreenMessage(
                            "movesj_parse_null_retry",
                            extra =
                                mapOf(
                                    "ocrToken" to ocrToken,
                                    "source" to sourceAppKey,
                                    "attempt" to attempt,
                                    "lineCount" to lines.size,
                                    "signals" to moveSjOcrSignals(lines),
                                    "relevantLines" to formatRelevantMoveSjOcrLines(ocrLines),
                                ),
                        )
                        runOnMain {
                            scheduleMoveSjRetry(
                                displayId = displayId,
                                attempt = attempt,
                                reason = "parse_incomplete",
                                sourceAppKey = sourceAppKey,
                                extra = mapOf("lineCount" to lines.size),
                            )
                        }
                    } else {
                        logLockscreenMessage(
                            "movesj_parse_null_no_retry",
                            extra =
                                mapOf(
                                    "ocrToken" to ocrToken,
                                    "source" to sourceAppKey,
                                    "attempt" to attempt,
                                    "lineCount" to lines.size,
                                    "signals" to moveSjOcrSignals(lines),
                                    "relevantLines" to formatRelevantMoveSjOcrLines(ocrLines),
                                ),
                        )
                    }
                }.onFailure { error ->
                    logLockscreenMessage(
                        "ocr_parse_failure",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to sourceAppKey,
                                "attempt" to attempt,
                                "message" to (error.message ?: error::class.java.simpleName),
                            ),
                    )
                    runOnMain {
                        scheduleMoveSjRetry(displayId, attempt, "parse_failure", sourceAppKey)
                    }
                }
            }
            .addOnFailureListener(ocrExecutor) { error ->
                logLockscreenMessage(
                    "ocr_failure",
                    extra =
                        mapOf(
                            "ocrToken" to ocrToken,
                            "source" to sourceAppKey,
                            "attempt" to attempt,
                            "message" to (error.message ?: ""),
                        ),
                )
                runOnMain { scheduleMoveSjRetry(displayId, attempt, "ocr_failure", sourceAppKey) }
            }
            .addOnCompleteListener(ocrExecutor) {
                runCatching { bitmap.recycle() }
                runCatching { recognizer.close() }
                finishOcrRequest(
                    ocrToken,
                    "ocr_request_complete",
                    mapOf("source" to sourceAppKey, "attempt" to attempt),
                    dispatchPendingMoveSj = true,
                )
            }
    }

    private fun canReadPhotos() = !selectingPhoto && connected === this && hasDisclosureConsent(this) &&
        SettingsManager.shouldShowTrafficLight() && SettingsManager.shouldKeepRuntimeActive() &&
        SettingsManager.isMonitoredAppEnabled("GooglePhotos")

    private fun enrichRouteIfNeededAndProcess(
        offerData: Map<String, Any>,
        displayId: Int,
        attempt: Int,
        ocrToken: Int,
    ) {
        val kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val totalMinutes = (offerData["minutos_total"] as? Number)?.toInt() ?: 0
        val originAddress = offerData["origin_address"]?.toString().orEmpty().trim()
        val destinationAddress = offerData["destination_address"]?.toString().orEmpty().trim()

        val needsRouteEstimate =
            (kmTotal <= 0.0 || totalMinutes <= 0) &&
                originAddress.isNotBlank() &&
                destinationAddress.isNotBlank()

        if (!needsRouteEstimate) {
            processOffer(offerData)
            return
        }

        val apiKey = SettingsManager.googleMapsApiKey.trim()
        if (apiKey.isBlank()) {
            logLockscreenMessage(
                "route_enrichment_skipped_no_key",
                extra = offerLogSummary(offerData),
            )
            return
        }

        Thread {
            val routeEstimate =
                runCatching {
                    estimateRoute(originAddress, destinationAddress, apiKey)
                }.getOrNull()

            val enrichedOffer =
                if (routeEstimate != null) {
                    offerData + mapOf(
                        "km_total" to routeEstimate.first,
                        "minutos_total" to routeEstimate.second,
                    )
                } else {
                    offerData
                }

            mainHandler.post {
                if (ocrToken != activeOcrToken) {
                    logLockscreenMessage(
                        "route_enrichment_stale_result",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "activeOcrToken" to activeOcrToken,
                                "attempt" to attempt,
                                "displayId" to displayId,
                            ),
                    )
                    return@post
                }

                if (routeEstimate == null) {
                    logLockscreenMessage(
                        "route_enrichment_failed",
                        extra = offerLogSummary(offerData),
                    )
                } else {
                    logLockscreenMessage(
                        "route_enrichment_success",
                        extra =
                            offerLogSummary(
                                enrichedOffer + mapOf(
                                    "km_total" to routeEstimate.first,
                                    "minutos_total" to routeEstimate.second,
                                ),
                            ),
                    )
                }

                processOffer(enrichedOffer)
            }
        }.start()
    }

    private fun estimateRoute(
        originAddress: String,
        destinationAddress: String,
        apiKey: String,
    ): Pair<Double, Int>? {
        val originQueries = googleRouteQueries(originAddress)
        val destinationQueries = googleRouteQueries(destinationAddress)

        for (origin in originQueries) {
            for (destination in destinationQueries) {
                val responseJson =
                    runCatching {
                        postRoutesRequest(origin, destination, apiKey)
                    }.getOrNull() ?: continue

                val routes = responseJson.optJSONArray("routes") ?: continue
                if (routes.length() == 0) {
                    continue
                }

                val route = routes.optJSONObject(0) ?: continue
                val distanceMeters = route.optDouble("distanceMeters", -1.0)
                val durationSeconds = googleDurationSeconds(route.optString("duration"))
                if (distanceMeters > 0.0 && durationSeconds > 0.0) {
                    return Pair(distanceMeters / 1000.0, (durationSeconds / 60.0).toInt().coerceAtLeast(1))
                }
            }
        }

        return null
    }

    private fun postRoutesRequest(
        origin: String,
        destination: String,
        apiKey: String,
    ): JSONObject? {
        val connection =
            URL("https://routes.googleapis.com/directions/v2:computeRoutes").openConnection() as HttpURLConnection
        return try {
            val payload =
                JSONObject()
                    .put("origin", JSONObject().put("address", origin))
                    .put("destination", JSONObject().put("address", destination))
                    .put("travelMode", "DRIVE")
                    .put("languageCode", "pt-BR")
                    .put("regionCode", "BR")

            connection.requestMethod = "POST"
            connection.connectTimeout = 8000
            connection.readTimeout = 5000
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            connection.setRequestProperty("X-Goog-Api-Key", apiKey)
            connection.setRequestProperty(
                "X-Goog-FieldMask",
                "routes.distanceMeters,routes.duration",
            )

            connection.outputStream.use { output ->
                output.write(payload.toString().toByteArray(Charsets.UTF_8))
            }

            val code = connection.responseCode
            if (code !in 200..299) {
                null
            } else {
                val body =
                    connection.inputStream.bufferedReader().use { it.readText() }
                JSONObject(body)
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun googleRouteQueries(address: String): List<String> {
        val normalized = normalizeAddress(address)
        val streetCandidate = extractStreetCandidate(normalized)
        val establishmentCandidate = normalized.split(Regex("\\s+-\\s+")).firstOrNull()?.trim().orEmpty()

        return listOf(
            googleAddressQuery(normalized),
            googleAddressQuery(streetCandidate),
            googleAddressQuery(establishmentCandidate),
        ).filter { it.isNotBlank() }.distinct()
    }

    private fun googleAddressQuery(address: String): String {
        val normalized = normalizeAddress(address)
        return if (normalized.lowercase().contains("brasil")) {
            normalized
        } else {
            "$normalized, Sao Joao del Rei, MG, Brasil"
        }
    }

    private fun extractStreetCandidate(address: String): String {
        val parts =
            address
                .split(Regex("\\s+-\\s+"))
                .map { it.trim() }
                .filter { it.isNotEmpty() }
        val streetIndex =
            parts.indexOfFirst {
                Regex("^(Rua|Avenida|Av\\.|R\\.|Travessa|Praca)\\b", RegexOption.IGNORE_CASE).containsMatchIn(it)
            }
        return if (streetIndex < 0) address else parts.drop(streetIndex).joinToString(", ")
    }

    private fun normalizeAddress(address: String): String {
        return address
            .replace("\n", " ")
            .replace(Regex("\\s+"), " ")
            .replace(Regex("\\bAv\\.\\s*", RegexOption.IGNORE_CASE), "Avenida ")
            .replace(Regex("\\bR\\.\\s*", RegexOption.IGNORE_CASE), "Rua ")
            .replace(Regex("\\bPca\\.\\s*", RegexOption.IGNORE_CASE), "Praca ")
            .replace(Regex("\\bPraca\\b", RegexOption.IGNORE_CASE), "Praca")
            .replace(Regex("\\bSao\\b", RegexOption.IGNORE_CASE), "Sao")
            .trim()
    }

    private fun googleDurationSeconds(value: String?): Double {
        if (value.isNullOrBlank()) {
            return -1.0
        }

        val normalized = value.trim().removeSuffix("s")
        return normalized.toDoubleOrNull() ?: -1.0
    }

    // One per request. After process returns, cleanup belongs to the completion listener.
    private class OcrStart {
        var phase = "Recorte da imagem"
        var crop: Bitmap? = null
        var client: com.google.mlkit.vision.text.TextRecognizer? = null

        fun releaseOnFailure() {
            runCatching { client?.close() }
            runCatching { crop?.recycle() }
        }
    }

    private fun runNinetyNineOcr(
        bitmap: Bitmap,
        ocrToken: Int,
        displayId: Int,
        attempt: Int,
        start: OcrStart,
    ) {
        val croppedBitmap = cropOfferRegion(bitmap, topFraction = 0.22f)
        start.crop = croppedBitmap
        start.phase = "Liberar imagem original"
        if (bitmap !== croppedBitmap) bitmap.recycle()

        start.phase = "InputImage.fromBitmap"
        val image = InputImage.fromBitmap(croppedBitmap, 0)
        start.phase = "TextRecognizerOptions.DEFAULT_OPTIONS"
        val options = TextRecognizerOptions.DEFAULT_OPTIONS
        start.phase = "TextRecognition.getClient"
        val recognizer = TextRecognition.getClient(options)
        start.client = recognizer

        start.phase = "recognizer.process"
        val task = recognizer.process(image)
        start.client = null
        start.crop = null
        start.phase = "Registrar callbacks"
        task
            .addOnSuccessListener(ocrExecutor) { visionText ->
                diagnostics.record("99", if (visionText.text.isBlank()) "empty" else "text")
                runCatching {
                    val ocrLines =
                        visionText.textBlocks
                            .flatMap { block -> block.lines }
                            .sortedWith(
                                compareBy(
                                    { line -> line.boundingBox?.top ?: Int.MAX_VALUE },
                                    { line -> line.boundingBox?.left ?: Int.MAX_VALUE },
                                ),
                            )
                            .mapNotNull { line ->
                                val bounds = line.boundingBox ?: return@mapNotNull null
                                val text = line.text.trim()
                                if (text.isEmpty()) return@mapNotNull null
                                NinetyNineOcrParser.OcrLine(
                                    text = text,
                                    left = bounds.left,
                                    top = bounds.top,
                                    right = bounds.right,
                                    bottom = bounds.bottom,
                                )
                            }
                    val lines = ocrLines.map { it.text }

                    if (isExpiredRideRequestOcrText(visionText.text, lines)) {
                        runOnMain { stopRideOfferPresentation() }
                        logLockscreenMessage(
                            "ocr_expired_ride_request_dialog",
                            extra = mapOf("ocrToken" to ocrToken, "source" to "99"),
                        )
                        return@runCatching
                    }

                    val offerData = ninetyNineOcrParser.parsePositionedOffer(visionText.text, ocrLines)
                    if (offerData == null) observeNavigation("99", visionText, croppedBitmap.height)
                    logLockscreenMessage(
                        "ocr_result",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to "99",
                                "attempt" to attempt,
                                "lineCount" to lines.size,
                                "parsedOffer" to (offerData != null),
                            ),
                    )
                    if (offerData != null) {
                        logLockscreenMessage("ocr_offer_parsed", extra = offerLogSummary(offerData))
                        runOnMain { processOffer(offerData, lines) }
                    } else if (shouldRetryNinetyNineParse(lines, attempt)) {
                        runOnMain {
                            scheduleNinetyNineProcessing("99", displayId, attempt + 1)
                        }
                    }
                }.onFailure { error ->
                    logLockscreenMessage(
                        "ocr_parse_failure",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to "99",
                                "attempt" to attempt,
                                "message" to (error.message ?: error::class.java.simpleName),
                            ),
                    )
                    if (attempt < maxNinetyNineOcrAttempts) {
                        runOnMain {
                            scheduleNinetyNineProcessing("99", displayId, attempt + 1)
                        }
                    }
                }
            }
            .addOnFailureListener(ocrExecutor) { error ->
                diagnostics.failure("99", "Processamento", error)
                logLockscreenMessage(
                    "ocr_failure",
                    extra =
                        mapOf(
                            "ocrToken" to ocrToken,
                            "source" to "99",
                            "attempt" to attempt,
                            "message" to (error.message ?: ""),
                        ),
                )
                if (attempt < maxNinetyNineOcrAttempts) {
                    runOnMain {
                        scheduleNinetyNineProcessing("99", displayId, attempt + 1)
                    }
                }
            }
            .addOnCompleteListener(ocrExecutor) {
                runCatching { croppedBitmap.recycle() }
                runCatching { recognizer.close() }
                finishOcrRequest(
                    ocrToken,
                    "ocr_request_complete",
                    mapOf("source" to "99", "attempt" to attempt),
                    dispatchPendingMoveSj = true,
                )
            }
    }

    private fun runUberOcr(
        bitmap: Bitmap,
        ocrToken: Int,
        displayId: Int,
        attempt: Int,
        start: OcrStart,
    ) {
        val croppedBitmap = if (trip.trackingLive) bitmap else cropOfferRegion(bitmap, topFraction = 0.35f)
        start.crop = croppedBitmap
        start.phase = "Liberar imagem original"
        if (bitmap !== croppedBitmap) bitmap.recycle()

        start.phase = "InputImage.fromBitmap"
        val image = InputImage.fromBitmap(croppedBitmap, 0)
        start.phase = "TextRecognizerOptions.DEFAULT_OPTIONS"
        val options = TextRecognizerOptions.DEFAULT_OPTIONS
        start.phase = "TextRecognition.getClient"
        val recognizer = TextRecognition.getClient(options)
        start.client = recognizer

        start.phase = "recognizer.process"
        val task = recognizer.process(image)
        start.client = null
        start.crop = null
        start.phase = "Registrar callbacks"
        task
            .addOnSuccessListener(ocrExecutor) { visionText ->
                diagnostics.record("Uber", if (visionText.text.isBlank()) "empty" else "text")
                runCatching {
                    val rawLines =
                        visionText.textBlocks
                            .flatMap { block -> block.lines }
                            .sortedWith(
                                compareBy(
                                    { line -> line.boundingBox?.top ?: Int.MAX_VALUE },
                                    { line -> line.boundingBox?.left ?: Int.MAX_VALUE },
                                ),
                            )
                            .mapNotNull { line ->
                                val bounds = line.boundingBox ?: return@mapNotNull null
                                val text = line.text.trim()
                                if (text.isEmpty()) return@mapNotNull null
                                MoveSjParser.OcrLine(
                                    text = text,
                                    left = bounds.left,
                                    top = bounds.top,
                                    right = bounds.right,
                                    bottom = bounds.bottom,
                                )
                            }
                    val ocrLines = OfferOcrLines.uber(rawLines)
                    val lines = ocrLines.map { it.text }

                    if (isExpiredRideRequestOcrText(visionText.text, lines)) {
                        runOnMain { stopRideOfferPresentation() }
                        logLockscreenMessage(
                            "ocr_expired_ride_request_dialog",
                            extra = mapOf("ocrToken" to ocrToken, "source" to "Uber"),
                        )
                        return@runCatching
                    }

                    val offerData = uberOcrParser.parsePositionedOffer(lines.joinToString("\n"), ocrLines)
                    if (offerData == null) observeNavigation("Uber", visionText, croppedBitmap.height)
                    logLockscreenMessage(
                        "ocr_result",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to "Uber",
                                "attempt" to attempt,
                                "lineCount" to lines.size,
                                "parsedOffer" to (offerData != null),
                            ),
                    )
                    if (offerData != null) {
                        logLockscreenMessage("ocr_offer_parsed", extra = offerLogSummary(offerData))
                        val cleaned = runCatching { UberOfferFields.clean(offerData, ocrLines) }
                            .getOrDefault(offerData)
                        runOnMain { processOffer(cleaned, lines) }
                    } else if (shouldRetryUberParse(lines, attempt)) {
                        runOnMain {
                            scheduleUberProcessing("Uber", displayId, attempt + 1)
                        }
                    }
                }.onFailure { error ->
                    logLockscreenMessage(
                        "ocr_parse_failure",
                        extra =
                            mapOf(
                                "ocrToken" to ocrToken,
                                "source" to "Uber",
                                "attempt" to attempt,
                                "message" to (error.message ?: error::class.java.simpleName),
                            ),
                    )
                    if (attempt < maxUberOcrAttempts) {
                        runOnMain {
                            scheduleUberProcessing("Uber", displayId, attempt + 1)
                        }
                    }
                }
            }
            .addOnFailureListener(ocrExecutor) { error ->
                diagnostics.failure("Uber", "Processamento", error)
                logLockscreenMessage(
                    "ocr_failure",
                    extra =
                        mapOf(
                            "ocrToken" to ocrToken,
                            "source" to "Uber",
                            "attempt" to attempt,
                            "message" to (error.message ?: ""),
                        ),
                )
                if (attempt < maxUberOcrAttempts) {
                    runOnMain {
                        scheduleUberProcessing("Uber", displayId, attempt + 1)
                    }
                }
            }
            .addOnCompleteListener(ocrExecutor) {
                runCatching { croppedBitmap.recycle() }
                runCatching { recognizer.close() }
                finishOcrRequest(
                    ocrToken,
                    "ocr_request_complete",
                    mapOf("source" to "Uber", "attempt" to attempt),
                    dispatchPendingMoveSj = true,
                )
            }
    }

    private fun cropOfferRegion(
        bitmap: Bitmap,
        topFraction: Float,
    ): Bitmap {
        val top = (bitmap.height * topFraction).toInt().coerceIn(0, bitmap.height - 1)
        val height = (bitmap.height - top).coerceAtLeast(1)
        return Bitmap.createBitmap(bitmap, 0, top, bitmap.width, height)
    }

    private fun screenshotToBitmap(screenshot: ScreenshotResult): Bitmap? {
        return try {
            val hardwareBuffer: HardwareBuffer = screenshot.hardwareBuffer
            val colorSpace: ColorSpace = screenshot.colorSpace
            val hardwareBitmap = Bitmap.wrapHardwareBuffer(hardwareBuffer, colorSpace)
            val bitmap = hardwareBitmap?.copy(Bitmap.Config.ARGB_8888, false)
            hardwareBuffer.close()
            hardwareBitmap?.recycle()
            bitmap
        } catch (_: Throwable) {
            null
        }
    }

    private var lastPhotoNotice: String? = null
    private var lastPhotoNoticeAt = 0L

    private fun observeNavigation(source: String, text: com.google.mlkit.vision.text.Text, height: Int): Boolean {
        if (source == "Uber" || source == "GooglePhotos") {
            runOnMain {
                if (connected === this && SettingsManager.shouldShowTrafficLight() &&
                    (source != "GooglePhotos" || canReadPhotos())) trip.observe(source, text.text)
            }
        }
        if (source == "99" && SystemClock.elapsedRealtime() >= (navigationUntil[source] ?: 0L)) return false
        return runCatching {
            val lines = text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                val box = line.boundingBox ?: return@mapNotNull null
                PickupNavigation.Line(line.text, box.left, box.top, box.right, box.bottom)
            }
            val signal = PickupNavigation.detect(source, lines, height) ?: return false
            runOnMain {
                if (connected !== this || !SettingsManager.shouldShowTrafficLight()) return@runOnMain
                if (source == "GooglePhotos") {
                    if (!canReadPhotos()) return@runOnMain
                    val status = PickupNavigation.description(signal)
                    diagnostics.photoStatus = status
                    val now = SystemClock.elapsedRealtime()
                    if (status != lastPhotoNotice || now - lastPhotoNoticeAt > 15_000L) {
                        lastPhotoNotice = status
                        lastPhotoNoticeAt = now
                        android.widget.Toast.makeText(this, status, android.widget.Toast.LENGTH_SHORT).show()
                    }
                }
                runCatching { trip.navigation(signal) }
                    .onFailure { navigationErrors++ }
            }
            true
        }.getOrElse {
            navigationErrors++
            false
        }
    }

    private fun notifyFlutter(data: Map<String, Any>, lines: List<String>?, fromPhotos: Boolean) {
        mainHandler.post {
            runCatching {
                val currentChannel = channel
                if (currentChannel == null) {
                    logLockscreenMessage("flutter_notify_channel_null", extra = offerLogSummary(data))
                    enqueuePendingDetectedRide(this, data)
                    return@runCatching
                }

                // Only enrich live delivery. The existing offline queue keeps its original payload.
                val liveData = if (lines == null) data else runCatching {
                    data + OfferLegs.extract(data, lines)
                }.getOrElse { data + ("legs_error" to true) }
                currentChannel.invokeMethod(
                    "onRaceDetected",
                    if (fromPhotos) liveData + ("from_photos" to true) else liveData,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            if (fromPhotos) {
                                diagnostics.photoStatus = if (result == true) "Oferta salva como pendente"
                                    else "Oferta não salva. Confira se já está em Corridas."
                            }
                            if (result == true && lines != null) {
                                val source = if (fromPhotos) "GooglePhotos" else data["platform_name"].toString()
                                navigationUntil[source] = SystemClock.elapsedRealtime() + 90_000L
                            }
                            debugLog(
                                "MoveSj invokeMethod onRaceDetected persisted summary=${offerLogSummary(data)}",
                            )
                        }

                        override fun error(
                            errorCode: String,
                            errorMessage: String?,
                            errorDetails: Any?,
                        ) {
                            logLockscreenMessage(
                                "flutter_notify_result_error",
                                extra =
                                    mapOf(
                                        "code" to errorCode,
                                        "message" to (errorMessage ?: ""),
                                    ),
                            )
                            enqueuePendingDetectedRide(this@ScreenReaderService, data)
                        }

                        override fun notImplemented() {
                            logLockscreenMessage(
                                "flutter_notify_not_implemented",
                                extra = offerLogSummary(data),
                            )
                            enqueuePendingDetectedRide(this@ScreenReaderService, data)
                        }
                    },
                )
                debugLog("MoveSj invokeMethod onRaceDetected summary=${offerLogSummary(data)}")
            }.onFailure { error ->
                logLockscreenMessage(
                    "flutter_notify_failure",
                    extra = mapOf("message" to (error.message ?: error::class.java.simpleName)),
                )
                enqueuePendingDetectedRide(this, data)
            }
        }
    }

    private fun runOnMain(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            action()
        } else {
            mainHandler.post(action)
        }
    }

    override fun onInterrupt() {
        cancelPhotoRead()
        pendingOverlayRunnable?.let(mainHandler::removeCallbacks)
        pendingMoveSjRunnable?.let(mainHandler::removeCallbacks)
        pendingNinetyNineRunnable?.let(mainHandler::removeCallbacks)
        pendingUberRunnable?.let(mainHandler::removeCallbacks)
        ocrWatchdogRunnable?.let(mainHandler::removeCallbacks)
        pendingOverlayRunnable = null
        pendingMoveSjRunnable = null
        pendingNinetyNineRunnable = null
        pendingUberRunnable = null
        ocrWatchdogRunnable = null
        ocrInFlight = false
        floatingOverlay?.hide()
        logLockscreenMessage("service_interrupt")
    }

    override fun onDestroy() {
        trip.hide()
        cancelPhotoRead()
        if (connected === this) connected = null
        ocrExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun stopRideOfferPresentation() {
        pendingOverlayRunnable?.let(mainHandler::removeCallbacks)
        pendingMoveSjRunnable?.let(mainHandler::removeCallbacks)
        pendingNinetyNineRunnable?.let(mainHandler::removeCallbacks)
        pendingUberRunnable?.let(mainHandler::removeCallbacks)
        pendingOverlayRunnable = null
        pendingMoveSjRunnable = null
        pendingNinetyNineRunnable = null
        pendingUberRunnable = null
        floatingOverlay?.hide()
        rideOfferNotificationDispatcher?.dismissLast()
    }

    private fun logLockscreenEvent(
        stage: String,
        event: AccessibilityEvent,
        extra: Map<String, Any?> = emptyMap(),
    ) {
        logLockscreenMessage(
            stage,
            extra =
                buildMap {
                    put("eventType", event.eventType)
                    put("eventPackage", event.packageName?.toString().orEmpty())
                    put("isKeyguardLocked", isKeyguardLocked())
                    put("isDeviceLocked", isDeviceLockedCompat())
                    putAll(extra)
                },
        )
    }

    private fun logLockscreenMessage(
        stage: String,
        extra: Map<String, Any?> = emptyMap(),
    ) {
        val app = extra["source"] as? String
        if (app != null) {
            if (stage == "ocr_result" && extra["parsedOffer"] == true) {
                diagnostics.record(app, "offer")
            } else {
                diagnostics.record(app, stage, extra["errorCode"] as? Int)
            }
        }
        if (!isDebugBuild()) return
        debugLog("$lockLogPrefix stage=$stage ${extra.entries.joinToString(" ") { "${it.key}=${it.value}" }}")
    }

    private fun debugLog(message: String) {
        if (isDebugBuild()) {
            Log.d(logTag, message)
        }
    }

    private fun isDebugBuild(): Boolean {
        return (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
    }

    private fun isKeyguardLocked(): Boolean {
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        return keyguardManager?.isKeyguardLocked == true
    }

    private fun isDeviceLockedCompat(): Boolean {
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
            keyguardManager?.isDeviceLocked == true
        } else {
            false
        }
    }

    private data class PendingMoveSjOcrRequest(
        val displayId: Int,
        val attempt: Int,
        val sourceAppKey: String,
    )
}
