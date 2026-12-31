package com.example.direcao_financeira_mobile

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityService.TakeScreenshotCallback
import android.app.KeyguardManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.hardware.HardwareBuffer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Display
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import com.example.direcao_financeira_mobile.parsers.MeLevaSjParser
import com.example.direcao_financeira_mobile.parsers.MoveSjParser
import com.example.direcao_financeira_mobile.parsers.NinetyNineOcrParser
import com.example.direcao_financeira_mobile.parsers.UberOcrParser
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.Normalizer
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

class ScreenReaderService : AccessibilityService() {
    private val logTag = "DF-MoveSjDebug"
    private val lockLogPrefix = "LOCK_DEBUG"
    private val ninetyNineDriverPackages = setOf(
        "com.app99.driver",
        "com.nineninetaxis.driver",
        "com.taxis99.driver",
    )
    private val uberDriverPackages = setOf("com.ubercab.driver")
    private val moveSjDriverPackage = "br.com.devbase.movesj.prestador"
    private val meLevaSjDriverPackage = "br.com.melevasj.taxi.drivermachine"
    private val googlePhotosPackage = "com.google.android.apps.photos"
    private val wazePackage = "com.waze"
    private val googleMapsPackage = "com.google.android.apps.maps"
    private val externalNavPackages = setOf(wazePackage, googleMapsPackage)

    private val minimumPlatformIntervalMs = 350L
    private val externalNavIntervalMs = 1_000L
    // AOSP enforces a hard 333ms minimum between takeScreenshot calls.
    private val minimumScreenshotIntervalMs = 350L
    private val maxRetryAttempts = 3
    private val maxMoveSjAttempts = 2
    private val maxPhotoAttempts = 3
    private val ocrWatchdogTimeoutMs = 8_000L
    private val duplicateOfferWindowMs = 20_000L
    private val maxOcrImageDimension = 1920

    private val moveSjParser = MoveSjParser()
    private val meLevaSjParser = MeLevaSjParser()
    private val ninetyNineOcrParser = NinetyNineOcrParser()
    private val uberOcrParser = UberOcrParser()
    private val photosReader = GooglePhotosOfferReader(uberOcrParser, ninetyNineOcrParser, meLevaSjParser)
    private val rideOfferDuplicateGuard = RideOfferDuplicateGuard(duplicateOfferWindowMs)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ocrExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val routeExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    // Reused on ocrExecutor thread only to save memory and initialization overhead.
    @Volatile private var sharedRecognizer: TextRecognizer? = null

    private var floatingOverlay: FloatingOverlay? = null
    private var rideOfferNotificationDispatcher: RideOfferNotificationDispatcher? = null

    // Per-platform scheduling and throttling state (no shared global slot across apps).
    private val lastProcessedByPlatform = ConcurrentHashMap<String, Long>()
    private val pendingScheduleByPlatform = ConcurrentHashMap<String, Runnable>()
    private val lastScreenshotRequestedAt = AtomicLong(0L)
    private val latestCaptureByLane = ConcurrentHashMap<String, Long>()
    private val timeoutRunnables = ConcurrentHashMap<Long, Runnable>()
    private val navigationUntil = ConcurrentHashMap<String, Long>()
    private val activeSequenceRunnables = mutableListOf<Runnable>()
    private val simulationCanceled = AtomicBoolean(false)

    private val diagnostics = ReaderDiagnostics()
    @Volatile private var navigationErrors = 0
    @Volatile private var lastPhotoNotice: String? = null
    @Volatile private var lastPhotoNoticeAt = 0L

    private val trip by lazy {
        ActiveRideOverlay(
            this,
            onRideMatched = { platform -> navigationUntil.remove(OfferIdentity.canonicalPlatform(platform)) },
        ) { channel }
    }

    private val captureQueue by lazy {
        OfferCaptureQueue<Bitmap>(
            maxPerPlatform = 3,
            maxTotal = 8,
            maxAgeMs = 6_000L,
            clockMs = { SystemClock.elapsedRealtime() },
            onDiscard = { task, reason ->
                diagnostics.recordDiscard(diagnosticApp(task.source, task.platformHint), reason)
                logLockscreenMessage(
                    "capture_discarded",
                    extra = mapOf(
                        "source" to diagnosticApp(task.source, task.platformHint),
                        "captureId" to task.captureId,
                        "reason" to reason,
                    ),
                )
            },
        )
    }

    private val coordinator by lazy {
        OfferProcessingCoordinator<Bitmap>(
            queue = captureQueue,
            maxConcurrency = 1,
            timeoutMs = ocrWatchdogTimeoutMs,
            clockMs = { SystemClock.elapsedRealtime() },
            scheduleTimeout = { captureId, runnable ->
                val prev = timeoutRunnables.put(captureId, runnable)
                prev?.let(mainHandler::removeCallbacks)
                mainHandler.postDelayed(runnable, ocrWatchdogTimeoutMs)
            },
            cancelTimeout = { captureId ->
                timeoutRunnables.remove(captureId)?.let(mainHandler::removeCallbacks)
            },
            dispatch = { runnable ->
                if (!ocrExecutor.isShutdown) ocrExecutor.execute(runnable)
            },
            recognize = { task, callback -> recognizeCapturedBitmap(task, callback) },
            onOfferAccepted = { processed -> handleProcessedOffer(processed) },
            onNoOffer = { task, reason, shouldRetry, waitMs, ocrMs ->
                val app = diagnosticApp(task.source, task.platformHint)
                diagnostics.recordTiming(app, waitMs, ocrMs)
                if (shouldRetry && !task.source.isSimulation) {
                    runOnMain {
                        schedulePlatformRetry(task.platformHint, task.displayId, task.attempt, reason)
                    }
                } else if (task.source == OfferCaptureSource.GOOGLE_PHOTOS &&
                    reason == "photo_not_recognized" &&
                    task.attempt < maxPhotoAttempts
                ) {
                    runOnMain { schedulePhotoRead(task.displayId, task.attempt + 1) }
                }
            },
            onFailure = { task, reason, error, shouldRetry ->
                val app = diagnosticApp(task.source, task.platformHint)
                if (error != null) {
                    diagnostics.failure(app, reason, error)
                } else {
                    diagnostics.record(app, "ocr_failure")
                }
                if (shouldRetry && !task.source.isSimulation) {
                    runOnMain {
                        schedulePlatformRetry(task.platformHint, task.displayId, task.attempt, reason)
                    }
                }
            },
            onTimeout = { task ->
                val app = diagnosticApp(task.source, task.platformHint)
                diagnostics.record(app, "ocr_watchdog_timeout")
                diagnostics.recordDiscard(app, "timeout")
                logLockscreenMessage(
                    "ocr_watchdog_timeout",
                    extra = mapOf("source" to app, "captureId" to task.captureId),
                )
            },
            onDiscard = { task, reason ->
                val app = diagnosticApp(task.source, task.platformHint)
                diagnostics.recordDiscard(app, reason)
            },
        )
    }

    companion object {
        fun showActiveRide(data: Map<*, *>?) {
            connected?.runOnMain {
                connected?.trip?.show(data)
            }
        }

        fun removeOfferCard(data: Map<*, *>?) {
            val service = connected ?: return
            service.runOnMain {
                val localId = data?.get("local_offer_id")?.toString()
                if (!localId.isNullOrBlank()) {
                    service.floatingOverlay?.removeOffer(localId)
                    return@runOnMain
                }
                val platform = data?.get("platform")?.toString() ?: return@runOnMain
                val amount = (data["amount"] as? Number)?.toInt() ?: 0
                val origin = data["origin"]?.toString()
                val destination = data["destination"]?.toString()
                val source = if (data["photo"] == true) OfferCaptureSource.GOOGLE_PHOTOS else OfferCaptureSource.LIVE
                service.floatingOverlay?.removeOfferByMatch(platform, amount, origin, destination, source)
            }
        }

        fun clearDiagnostics() {
            connected?.diagnostics?.resetCounters()
        }

        fun updateRuntimeDiagnostics(
            activeRideSummary: String?,
            nextRideSummary: String?,
            simultaneousCount: Int?,
        ) {
            connected?.diagnostics?.let { diag ->
                activeRideSummary?.let { diag.activeRideSummary = it }
                nextRideSummary?.let { diag.nextRideSummary = it }
                simultaneousCount?.let { diag.simultaneousOffersCount = it }
            }
        }

        @Volatile private var connected: ScreenReaderService? = null
        @Volatile var selectingPhoto = false
        @Volatile private var ownExternalNavUntil = 0L

        fun suppressExternalNavTemporarily(durationMs: Long = 10_000L) {
            ownExternalNavUntil = SystemClock.elapsedRealtime() + durationMs
        }

        fun photoTestEnabled() = connected?.canReadPhotos() == true

        fun readSelectedPhoto(uri: Uri, result: MethodChannel.Result) {
            val service = connected
            if (service == null || !service.canReadPhotos()) {
                result.success("O leitor do Google Fotos está desativado.")
                return
            }
            service.processSelectedPhoto(uri, result)
        }

        fun readSelectedPhotoSequence(
            uris: List<Uri>,
            intervalMs: Long,
            result: MethodChannel.Result,
        ) {
            val service = connected
            if (service == null || !service.canReadPhotos()) {
                result.success("Ligue o Semáforo e habilite Google Fotos nos apps monitorados.")
                return
            }
            if (uris.isEmpty()) {
                result.success("Nenhum print selecionado.")
                return
            }
            service.processSelectedPhotoSequence(uris, intervalMs.coerceIn(250L, 15_000L), result)
        }

        fun runSimulationScenario(scenario: String, result: MethodChannel.Result) {
            val service = connected
            if (service == null || !SettingsManager.shouldShowTrafficLight()) {
                result.success("Ligue o Semáforo para executar a simulação isolada.")
                return
            }
            service.executeSimulatedScenario(scenario, result)
        }

        fun readerStatus(context: Context, enabled: Boolean): String = buildString {
            appendLine("Android API ${Build.VERSION.SDK_INT}")
            appendLine((context.applicationContext as DriverApplication).mlKitStatus)
            appendLine(
                when {
                    Build.VERSION.SDK_INT < 30 -> "A captura exige Android 11 ou superior."
                    !hasDisclosureConsent(context) -> "Ative o Semáforo na aba Jornada e confirme a autorização."
                    !enabled -> "Ative a acessibilidade do Direção Financeira."
                    connected == null -> "Serviço desconectado. Desative e reative a acessibilidade do app."
                    !SettingsManager.shouldKeepRuntimeActive() -> "Serviço conectado · Monitoramento inativo"
                    !SettingsManager.shouldShowTrafficLight() -> "Serviço conectado. Ligue o Semáforo na aba Jornada."
                    else -> "Serviço conectado · Semáforo ligado"
                },
            )
            connected?.let { service ->
                val queueCounts = service.coordinator.queuedByPlatform()
                val bubbleState = if (AppBubbleService.isRunning()) "Visível" else "Desativado"
                appendLine("\nComponentes independentes")
                appendLine("Botão principal: $bubbleState")
                appendLine("Semáforo: ${service.floatingOverlay?.stateLabel() ?: "Oculto"}")
                appendLine("Painel corrida ativa: ${service.trip.stateLabel}")
                appendLine("Ofertas simultâneas visíveis: ${service.floatingOverlay?.activeOfferCount() ?: 0}")
                appendLine("Corrida ativa: ${service.diagnostics.activeRideSummary}")
                appendLine("Próxima corrida: ${service.diagnostics.nextRideSummary}")
                appendLine("OCR em execução: ${service.coordinator.inFlightCount()} · Fila total: ${service.coordinator.queuedCount()}")

                for (app in listOf("Uber", "99", "MoveSj", "MeLevaSJ", "GooglePhotos", "Waze", "GoogleMaps")) {
                    val isExternal = app == "Waze" || app == "GoogleMaps"
                    val state = when {
                        isExternal -> if (service.activePostOfferPlatforms(SystemClock.elapsedRealtime()).isNotEmpty()) {
                            "aguardando embarque"
                        } else {
                            "em espera"
                        }
                        SettingsManager.isMonitoredAppEnabled(app) -> "monitorado"
                        else -> "desativado"
                    }
                    val label = when (app) {
                        "GooglePhotos" -> "Google Fotos"
                        "GoogleMaps" -> "Google Maps"
                        "MoveSj" -> "MoveSJ"
                        else -> app
                    }
                    appendLine("\n$label · $state")
                    appendLine(service.diagnostics.summary(app, queued = queueCounts[app] ?: 0))
                }
            }
            appendLine("\nContadores em memória desde a conexão (sem endereços nem textos pessoais).")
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
            val prefs = context.applicationContext.getSharedPreferences(
                pendingDetectedRidesPrefs,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(pendingDetectedRidesKey, null) ?: return emptyList()
            val items = runCatching {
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

        private fun enqueuePendingDetectedRide(context: Context, data: Map<String, Any>) {
            val prefs = context.applicationContext.getSharedPreferences(
                pendingDetectedRidesPrefs,
                Context.MODE_PRIVATE,
            )
            val current = runCatching {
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
            data.forEach { (key, value) -> json.put(key, value) }
            return json
        }

        private fun jsonObjectToMap(json: JSONObject): Map<String, Any?> = buildMap {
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
        if (event.packageName?.toString() != googlePhotosPackage &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) return
        if (!hasDisclosureConsent(this)) return

        if (!SettingsManager.shouldKeepRuntimeActive()) {
            pauseAllProcessing()
            trip.hide()
            floatingOverlay?.hide()
            return
        }

        if (!SettingsManager.shouldShowTrafficLight()) {
            trip.hide()
            cancelPendingPlatform("GooglePhotos")
            coordinator.cancelSource(OfferCaptureSource.GOOGLE_PHOTOS)
            return
        }

        val packageName = event.packageName?.toString()
        if (packageName.isNullOrBlank() ||
            !isSupportedRidePackage(packageName) ||
            !isRelevantMonitoredPackage(packageName)
        ) {
            return
        }

        val platform = resolveAppKey(packageName) ?: return
        diagnostics.record(platform, "event")

        if (platform == "GooglePhotos") {
            if (selectingPhoto) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                schedulePhotoRead(event.displayId, 1)
            }
            return
        }

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            cancelPendingPlatform("GooglePhotos")
        }

        if (shouldThrottlePlatform(platform)) {
            diagnostics.recordDiscard(platform, "throttled")
            return
        }

        schedulePlatformCapture(platform, event.displayId, attempt = 1)
    }

    private fun shouldThrottlePlatform(platform: String): Boolean {
        val now = SystemClock.elapsedRealtime()
        val interval = if (platform == "Waze" || platform == "GoogleMaps") {
            externalNavIntervalMs
        } else {
            minimumPlatformIntervalMs
        }
        val last = lastProcessedByPlatform[platform] ?: 0L
        if (now - last < interval) return true
        lastProcessedByPlatform[platform] = now
        return false
    }

    private fun cancelPendingPlatform(platform: String) {
        pendingScheduleByPlatform.remove(platform)?.let(mainHandler::removeCallbacks)
    }

    private fun cancelScheduledSimulations() {
        simulationCanceled.set(true)
        activeSequenceRunnables.forEach(mainHandler::removeCallbacks)
        activeSequenceRunnables.clear()
    }

    private fun pauseAllProcessing() {
        cancelScheduledSimulations()
        pendingScheduleByPlatform.values.forEach(mainHandler::removeCallbacks)
        pendingScheduleByPlatform.clear()
        timeoutRunnables.values.forEach(mainHandler::removeCallbacks)
        timeoutRunnables.clear()
        coordinator.cancelAll()
    }

    private fun schedulePhotoRead(displayId: Int, attempt: Int) {
        if (pendingScheduleByPlatform.containsKey("GooglePhotos")) return
        val runnable = Runnable {
            pendingScheduleByPlatform.remove("GooglePhotos")
            if (!canReadPhotos()) return@Runnable
            captureScreenToQueue("GooglePhotos", OfferCaptureSource.GOOGLE_PHOTOS, displayId, attempt)
        }
        pendingScheduleByPlatform["GooglePhotos"] = runnable
        mainHandler.postDelayed(runnable, if (attempt == 1) 450L else 700L)
    }

    private fun schedulePlatformCapture(platform: String, displayId: Int, attempt: Int) {
        cancelPendingPlatform(platform)
        val now = SystemClock.elapsedRealtime()
        val sinceLastShot = now - lastScreenshotRequestedAt.get()
        val delayMs = if (sinceLastShot in 0 until minimumScreenshotIntervalMs) {
            minimumScreenshotIntervalMs - sinceLastShot
        } else {
            0L
        }
        val runnable = Runnable {
            pendingScheduleByPlatform.remove(platform)
            val source = if (platform == "GooglePhotos") OfferCaptureSource.GOOGLE_PHOTOS else OfferCaptureSource.LIVE
            captureScreenToQueue(platform, source, displayId, attempt)
        }
        pendingScheduleByPlatform[platform] = runnable
        if (delayMs > 0L) {
            mainHandler.postDelayed(runnable, delayMs)
        } else {
            mainHandler.post(runnable)
        }
    }

    private fun schedulePlatformRetry(
        platform: String,
        displayId: Int,
        attempt: Int,
        reason: String,
    ) {
        val maxAttempts = if (platform == "MoveSj" || platform == "MeLevaSJ") maxMoveSjAttempts else maxRetryAttempts
        if (attempt >= maxAttempts) {
            diagnostics.recordDiscard(platform, "retry_exhausted_$reason")
            return
        }
        if (!SettingsManager.shouldKeepRuntimeActive() || !SettingsManager.shouldShowTrafficLight()) return
        val retryDelay = if (platform == "MoveSj" || platform == "MeLevaSJ") 350L else 220L
        cancelPendingPlatform(platform)
        val runnable = Runnable {
            pendingScheduleByPlatform.remove(platform)
            captureScreenToQueue(platform, OfferCaptureSource.LIVE, displayId, attempt + 1)
        }
        pendingScheduleByPlatform[platform] = runnable
        mainHandler.postDelayed(runnable, retryDelay)
    }

    /**
     * Step 1: Capture the screen while the offer is visible and enqueue immediately.
     * OCR happens independently inside OfferProcessingCoordinator with bounded concurrency.
     */
    private fun captureScreenToQueue(
        platformHint: String,
        source: OfferCaptureSource,
        displayId: Int,
        attempt: Int,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            diagnostics.recordDiscard(platformHint, "sdk_below_30")
            return
        }
        val now = SystemClock.elapsedRealtime()
        val lastShot = lastScreenshotRequestedAt.get()
        if (now - lastShot < minimumScreenshotIntervalMs) {
            val retryWait = (minimumScreenshotIntervalMs - (now - lastShot)).coerceAtLeast(60L)
            cancelPendingPlatform(platformHint)
            val deferred = Runnable {
                pendingScheduleByPlatform.remove(platformHint)
                captureScreenToQueue(platformHint, source, displayId, attempt)
            }
            pendingScheduleByPlatform[platformHint] = deferred
            mainHandler.postDelayed(deferred, retryWait)
            return
        }
        lastScreenshotRequestedAt.set(now)
        val screenshotDisplayId = if (displayId >= 0) displayId else Display.DEFAULT_DISPLAY

        try {
            takeScreenshot(
                screenshotDisplayId,
                ocrExecutor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(screenshot: ScreenshotResult) {
                        val capturedAt = SystemClock.elapsedRealtime()
                        val bitmap = screenshotToBitmap(screenshot)
                        val app = diagnosticApp(source, platformHint)
                        if (bitmap == null) {
                            diagnostics.record(app, "ocr_bitmap_null")
                            diagnostics.recordDiscard(app, "bitmap_null")
                            runOnMain { schedulePlatformRetry(platformHint, displayId, attempt, "bitmap_null") }
                            return
                        }
                        diagnostics.record(app, "ocr_screenshot_success")
                        coordinator.submitCapture(
                            platformHint = platformHint,
                            source = source,
                            displayId = displayId,
                            attempt = attempt,
                            payload = bitmap,
                            capturedAtElapsedMs = capturedAt,
                            onRelease = { safeRecycle(bitmap) },
                        )
                    }

                    override fun onFailure(errorCode: Int) {
                        val app = diagnosticApp(source, platformHint)
                        diagnostics.record(app, "ocr_screenshot_failure", errorCode)
                        diagnostics.recordDiscard(app, "screenshot_error_$errorCode")
                        if (errorCode == ERROR_TAKE_SCREENSHOT_INTERVAL_TIME_SHORT) {
                            runOnMain { schedulePlatformRetry(platformHint, displayId, attempt, "interval_short") }
                        }
                    }
                },
            )
        } catch (error: Throwable) {
            val app = diagnosticApp(source, platformHint)
            diagnostics.record(app, "ocr_screenshot_request_throw")
            diagnostics.failure(app, "takeScreenshot", error)
        }
    }

    private fun getOrCreateRecognizer(): TextRecognizer {
        val current = sharedRecognizer
        if (current != null) return current
        return TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS).also {
            sharedRecognizer = it
        }
    }

    private fun recognizeCapturedBitmap(
        task: CaptureTask<Bitmap>,
        callback: RecognitionCallback,
    ) {
        val app = diagnosticApp(task.source, task.platformHint)
        val original = task.payload
        if (original.isRecycled) {
            callback.onNoOffer("bitmap_recycled", shouldRetry = false)
            return
        }

        // Upscale small Google Photos screenshots on retry; otherwise cap largest dimension for RAM/battery.
        val scaled: Bitmap = prepareBitmapForOcr(original, task.source, task.attempt)
        val ownsScaled = scaled !== original
        val image = try {
            InputImage.fromBitmap(scaled, 0)
        } catch (error: Throwable) {
            if (ownsScaled) safeRecycle(scaled)
            callback.onFailure("InputImage.fromBitmap", error, shouldRetry = false)
            return
        }

        val recognizer = try {
            getOrCreateRecognizer()
        } catch (error: Throwable) {
            if (ownsScaled) safeRecycle(scaled)
            callback.onFailure("TextRecognition.getClient", error, shouldRetry = false)
            return
        }

        recognizer.process(image)
            .addOnSuccessListener(ocrExecutor) { visionText ->
                try {
                    handleVisionText(task, scaled.width, scaled.height, visionText, callback)
                } catch (error: Throwable) {
                    callback.onFailure("ocr_parse_failure", error, shouldRetry = true)
                } finally {
                    if (ownsScaled) safeRecycle(scaled)
                }
            }
            .addOnFailureListener(ocrExecutor) { error ->
                if (ownsScaled) safeRecycle(scaled)
                sharedRecognizer?.let { runCatching { it.close() } }
                sharedRecognizer = null
                diagnostics.failure(app, "recognizer.process", error)
                callback.onFailure("ocr_failure", error, shouldRetry = true)
            }
    }

    private fun prepareBitmapForOcr(
        bitmap: Bitmap,
        source: OfferCaptureSource,
        attempt: Int,
    ): Bitmap {
        if (source == OfferCaptureSource.GOOGLE_PHOTOS &&
            attempt > 1 &&
            bitmap.width <= 800 &&
            bitmap.height <= 1700
        ) {
            return Bitmap.createScaledBitmap(bitmap, bitmap.width * 2, bitmap.height * 2, true)
        }
        val longest = maxOf(bitmap.width, bitmap.height)
        if (longest > maxOcrImageDimension) {
            val w = (bitmap.width * maxOcrImageDimension.toLong() / longest).toInt().coerceAtLeast(1)
            val h = (bitmap.height * maxOcrImageDimension.toLong() / longest).toInt().coerceAtLeast(1)
            return Bitmap.createScaledBitmap(bitmap, w, h, true)
        }
        return bitmap
    }

    private fun handleVisionText(
        task: CaptureTask<Bitmap>,
        imageWidth: Int,
        imageHeight: Int,
        visionText: Text,
        callback: RecognitionCallback,
    ) {
        val rawLines = visionText.textBlocks
            .flatMap { it.lines }
            .sortedWith(
                compareBy(
                    { it.boundingBox?.top ?: Int.MAX_VALUE },
                    { it.boundingBox?.left ?: Int.MAX_VALUE },
                ),
            )
            .mapNotNull { line ->
                val text = line.text.trim()
                val box = line.boundingBox ?: return@mapNotNull null
                if (text.isEmpty()) null
                else MoveSjParser.OcrLine(text, box.left, box.top, box.right, box.bottom)
            }
        val lines = rawLines.map { it.text }
        val app = diagnosticApp(task.source, task.platformHint)
        diagnostics.record(app, if (lines.isEmpty()) "empty" else "text")

        // Ignore OCR lines obscured by our own overlays (bubble, traffic light, active ride pill).
        val effectiveRawLines = filterOwnOverlayLines(rawLines, imageWidth, imageHeight)
        val effectiveText = if (effectiveRawLines.size == rawLines.size) {
            visionText.text
        } else {
            effectiveRawLines.joinToString("\n") { it.text }
        }
        val effectiveLines = effectiveRawLines.map { it.text }

        if (task.source == OfferCaptureSource.GOOGLE_PHOTOS) {
            if (!canReadPhotos()) {
                callback.onNoOffer("photos_disabled")
                return
            }
            if (isExpiredRideRequestOcrText(effectiveText, effectiveLines)) {
                callback.onNoOffer("expired_dialog")
                return
            }
            val reading = photosReader.read(effectiveRawLines)
            val offer = reading.offer
            diagnostics.photoStatus = reading.status
            if (offer == null) {
                val nav = observeNavigation("GooglePhotos", effectiveRawLines, imageHeight)
                callback.onNoOffer(if (nav) "photo_navigation" else "photo_not_recognized")
                return
            }
            val detectedPlatform = OfferIdentity.canonicalPlatform(offer["platform_name"]?.toString())
            diagnostics.photoOffer(detectedPlatform)
            callback.onRecognized(detectedPlatform, offer, reading.lines)
            return
        }

        if (isExpiredRideRequestOcrText(effectiveText, effectiveLines)) {
            rideOfferDuplicateGuard.expireActiveSession(task.platformHint, task.source)
            callback.onNoOffer("expired_ride_request")
            return
        }

        if (task.platformHint == "Waze" || task.platformHint == "GoogleMaps") {
            val navDetected = observeExternalNavigation(task.platformHint, effectiveRawLines, imageHeight)
            callback.onNoOffer(
                if (navDetected) "external_navigation_detected" else "external_navigation_no_match",
                shouldRetry = false,
            )
            return
        }

        // Verify actual platform visible in the image (never trust stale originating package blindly!).
        val classified = OfferPlatformClassifier.classify(
            effectiveText,
            effectiveRawLines,
            platformHint = task.platformHint,
        )
        val effectivePlatform = when {
            classified != null -> {
                if (classified != task.platformHint) {
                    diagnostics.recordDiscard(task.platformHint, "reclassified_to_$classified")
                }
                if (!SettingsManager.isMonitoredAppEnabled(classified)) {
                    diagnostics.recordDiscard(classified, "platform_disabled")
                    callback.onNoOffer("platform_disabled")
                    return
                }
                classified
            }
            hasConflictingPriceOffer(effectiveText) -> {
                diagnostics.recordDiscard(task.platformHint, "ambiguous_platform")
                callback.onNoOffer("ambiguous_platform")
                return
            }
            else -> task.platformHint
        }

        val parsedPair: Pair<Map<String, Any>, List<String>>? = when (effectivePlatform) {
            "Uber" -> {
                val uberLines = OfferOcrLines.uber(effectiveRawLines)
                val labels = uberLines.map { it.text }
                val offer = uberOcrParser.parsePositionedOffer(labels.joinToString("\n"), uberLines)
                offer?.let {
                    val cleaned = runCatching { UberOfferFields.clean(it, uberLines) }.getOrDefault(it)
                    cleaned to labels
                }
            }
            "99" -> {
                val norm = OfferOcrLines.normalize(effectiveRawLines)
                val ninetyNineLines = norm.map {
                    NinetyNineOcrParser.OcrLine(it.text, it.left, it.top, it.right, it.bottom)
                }
                val labels = norm.map { it.text }
                val joined = labels.joinToString("\n")
                val statsCount = ninetyNineOcrParser.countRouteStats(joined)
                if (statsCount < 2 && task.attempt < maxRetryAttempts) {
                    callback.onNoOffer("99_partial_stats_retry", shouldRetry = true)
                    return
                }
                ninetyNineOcrParser.parsePositionedOffer(joined, ninetyNineLines)?.let { offer ->
                    val tagged = if (statsCount < 2) offer + ("stats_incomplete" to true) else offer
                    tagged to labels
                }
            }
            "MeLevaSJ" -> {
                val norm = OfferOcrLines.normalize(effectiveRawLines)
                meLevaSjParser.parsePositionedOcrOffer(effectiveText, norm)
                    ?.let { it to norm.map { l -> l.text } }
            }
            "MoveSj" -> {
                val norm = OfferOcrLines.normalize(effectiveRawLines)
                moveSjParser.parsePositionedOcrOffer(effectiveText, norm)
                    ?.let { it to norm.map { l -> l.text } }
            }
            else -> null
        }

        if (parsedPair != null) {
            callback.onRecognized(effectivePlatform, parsedPair.first, parsedPair.second)
            return
        }

        val navDetected = observeNavigation(effectivePlatform, effectiveRawLines, imageHeight)
        if (!navDetected && shouldRetryForPlatform(effectivePlatform, effectiveLines, task.attempt)) {
            callback.onNoOffer("parse_incomplete", shouldRetry = true)
        } else {
            rideOfferDuplicateGuard.onNoOfferFrame(
                effectivePlatform,
                SystemClock.elapsedRealtime(),
                OfferCaptureSource.LIVE,
            )
            callback.onNoOffer(if (navDetected) "navigation_detected" else "no_offer_detected")
        }
    }

    private fun hasConflictingPriceOffer(rawText: String): Boolean {
        val lower = normalizedText(rawText)
        val hasUber = lower.contains("uberx") || lower.contains("uber comfort")
        val has99 = lower.contains("99pop") || lower.contains("aceitar por r$")
        return hasUber && has99
    }

    private fun shouldRetryForPlatform(platform: String, lines: List<String>, attempt: Int): Boolean {
        val maxAttempts = if (platform == "MoveSj" || platform == "MeLevaSJ") maxMoveSjAttempts else maxRetryAttempts
        if (attempt >= maxAttempts) return false
        val normalized = lines.joinToString(" ") { normalizedText(it) }
        return normalized.contains("r$") ||
            normalized.contains("aceitar") ||
            normalized.contains("recusar") ||
            (normalized.contains("km") && normalized.contains("min"))
    }

    private fun handleProcessedOffer(processed: ProcessedOffer) {
        val diagApp = diagnosticApp(processed.source, processed.platform)
        diagnostics.recordTiming(diagApp, processed.queueWaitMs, processed.ocrDurationMs)
        diagnostics.record(diagApp, "offer")

        val laneKey = "${processed.source.code}:${processed.platform}"
        latestCaptureByLane[laneKey] = processed.captureId

        runOnMain {
            if (!SettingsManager.shouldShowTrafficLight()) return@runOnMain
            if (processed.source == OfferCaptureSource.GOOGLE_PHOTOS && !canReadPhotos()) return@runOnMain

            val needsRoute = needsRouteEnrichment(processed.offerData)
            if (needsRoute && processed.source != OfferCaptureSource.SIMULATION) {
                enrichRouteIfNeededAndProcess(processed, laneKey)
            } else {
                processOffer(
                    offerData = processed.offerData,
                    lines = processed.lines,
                    source = processed.source,
                    captureId = processed.captureId,
                    classifiedPlatform = processed.platform,
                    originatingPlatformHint = processed.platformHint,
                )
            }
        }
    }

    private fun needsRouteEnrichment(offerData: Map<String, Any>): Boolean {
        val km = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val min = (offerData["minutos_total"] as? Number)?.toInt() ?: 0
        val origin = offerData["origin_address"]?.toString().orEmpty().trim()
        val dest = offerData["destination_address"]?.toString().orEmpty().trim()
        return (km <= 0.0 || min <= 0) && origin.isNotBlank() && dest.isNotBlank()
    }

    private fun enrichRouteIfNeededAndProcess(processed: ProcessedOffer, laneKey: String) {
        val apiKey = SettingsManager.googleMapsApiKey.trim()
        if (apiKey.isBlank()) {
            diagnostics.recordDiscard(diagnosticApp(processed.source, processed.platform), "route_missing_no_key")
            processOffer(processed.offerData, processed.lines, processed.source, processed.captureId, processed.platform)
            return
        }
        val origin = processed.offerData["origin_address"]?.toString().orEmpty().trim()
        val dest = processed.offerData["destination_address"]?.toString().orEmpty().trim()
        if (routeExecutor.isShutdown) return
        routeExecutor.execute {
            val estimate = runCatching { estimateRoute(origin, dest, apiKey) }.getOrNull()
            val enriched = if (estimate != null) {
                processed.offerData + mapOf(
                    "km_total" to estimate.first,
                    "minutos_total" to estimate.second,
                    "route_enriched" to true,
                )
            } else {
                processed.offerData
            }
            mainHandler.post {
                val latestForLane = latestCaptureByLane[laneKey] ?: 0L
                if (processed.captureId < latestForLane) {
                    diagnostics.recordDiscard(diagnosticApp(processed.source, processed.platform), "stale_route_enrichment")
                    return@post
                }
                processOffer(
                    offerData = enriched,
                    lines = processed.lines,
                    source = processed.source,
                    captureId = processed.captureId,
                    classifiedPlatform = processed.platform,
                    originatingPlatformHint = processed.platformHint,
                )
            }
        }
    }

    private fun processOffer(
        offerData: Map<String, Any>,
        lines: List<String>?,
        source: OfferCaptureSource,
        captureId: Long,
        classifiedPlatform: String,
        originatingPlatformHint: String = classifiedPlatform,
    ) {
        if (offerData.isEmpty() || !SettingsManager.shouldShowTrafficLight()) return
        if (!isMeaningfulOffer(offerData)) {
            if (source != OfferCaptureSource.SIMULATION) {
                diagnostics.recordDiscard(diagnosticApp(source, classifiedPlatform), "not_meaningful")
                return
            }
        }

        val appKey = OfferIdentity.canonicalPlatform(classifiedPlatform)
        val diagApp = diagnosticApp(source, appKey)
        if (appKey == "MoveSj" && source == OfferCaptureSource.LIVE) {
            if (!hasValidPassengerName(offerData)) {
                diagnostics.recordDiscard(diagApp, "invalid_passenger")
                return
            }
            if (!rideOfferDuplicateGuard.hasReliableMoveSjOfferData(offerData)) {
                diagnostics.recordDiscard(diagApp, "unreliable_movesj_data")
                return
            }
        }

        val nowElapsed = SystemClock.elapsedRealtime()
        val resolution = rideOfferDuplicateGuard.resolveOffer(
            offerData = offerData,
            nowElapsed = nowElapsed,
            source = source,
            originatingPlatformHint = originatingPlatformHint,
        )
        when (resolution) {
            is OfferResolution.Duplicate -> {
                diagnostics.record(diagApp, "duplicate")
                diagnostics.recordDiscard(diagApp, "duplicate_${resolution.reason}")
                return
            }
            is OfferResolution.Enrich -> {
                val legsMap = if (lines == null) null else runCatching {
                    OfferLegs.extract(resolution.mergedOfferData, lines)["offer_legs"] as? Map<*, *>
                }.getOrNull()
                val enrichedIdentity = OfferIdentity.fromOfferData(
                    captureId = captureId,
                    platform = appKey,
                    source = source,
                    detectedAtEpochMs = System.currentTimeMillis(),
                    offerData = resolution.mergedOfferData + ("local_offer_id" to resolution.existingOfferId),
                    legs = legsMap,
                )
                val enrichedPayload = enrichedIdentity.toPayloadMap(resolution.mergedOfferData) + ("is_enrichment" to true)
                diagnostics.recordDiscard(diagApp, "session_enriched_${resolution.reason}")
                runCatching {
                    floatingOverlay?.show(enrichedPayload)
                }
                if (source == OfferCaptureSource.LIVE) {
                    rideOfferNotificationDispatcher?.show(enrichedPayload)
                }
                if (source != OfferCaptureSource.SIMULATION) {
                    notifyFlutter(enrichedPayload, lines, source == OfferCaptureSource.GOOGLE_PHOTOS)
                }
                return
            }
            OfferResolution.New -> Unit
        }

        val legsMap = if (lines == null) null else runCatching {
            OfferLegs.extract(offerData, lines)["offer_legs"] as? Map<*, *>
        }.getOrNull()
        val identity = OfferIdentity.fromOfferData(
            captureId = captureId,
            platform = appKey,
            source = source,
            detectedAtEpochMs = System.currentTimeMillis(),
            offerData = offerData,
            legs = legsMap,
        )
        val detectedOfferData = identity.toPayloadMap(offerData)
        rideOfferDuplicateGuard.rememberAcceptedOffer(detectedOfferData, nowElapsed, source = source)

        // Never cancel another platform's overlay card! Enqueue into FloatingOverlay directly.
        runCatching {
            floatingOverlay?.let {
                it.show(detectedOfferData)
                diagnostics.record(diagApp, "card")
                diagnostics.simultaneousOffersCount = it.activeOfferCount()
                diagnostics.trafficLightOverlayState = it.stateLabel()
            } ?: diagnostics.record(diagApp, "card_failure")
        }.onFailure {
            diagnostics.record(diagApp, "card_failure")
        }

        // Simulation never posts live system notifications or real pending rides in Supabase/real storage.
        if (source == OfferCaptureSource.SIMULATION) {
            diagnostics.photoStatus = "Simulação isolada: ${identity.platform} ${detectedOfferData["valor_bruto"]}"
            return
        }

        if (source == OfferCaptureSource.LIVE) {
            rideOfferNotificationDispatcher?.show(detectedOfferData)
        }
        notifyFlutter(detectedOfferData, lines, source == OfferCaptureSource.GOOGLE_PHOTOS)
    }

    private fun processSelectedPhoto(uri: Uri, result: MethodChannel.Result) {
        cancelPendingPlatform("GooglePhotos")
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success("A seleção de prints exige Android 9 ou superior.")
            return
        }
        diagnostics.photoStatus = "Abrindo imagem selecionada"
        enqueuePhotoUri(uri, attempt = maxPhotoAttempts) { ok ->
            result.success(
                if (ok) "Print enviado ao leitor. Confira o diagnóstico."
                else "Não foi possível abrir a imagem selecionada.",
            )
        }
    }

    private fun processSelectedPhotoSequence(
        uris: List<Uri>,
        intervalMs: Long,
        result: MethodChannel.Result,
    ) {
        cancelScheduledSimulations()
        simulationCanceled.set(false)
        diagnostics.photoStatus = "Simulando sequência (${uris.size} prints)"
        uris.forEachIndexed { index, uri ->
            val runnable = Runnable {
                if (simulationCanceled.get() || !canReadPhotos()) return@Runnable
                enqueuePhotoUri(uri, attempt = maxPhotoAttempts) { _ ->
                    diagnostics.photoStatus = "Sequência: print ${index + 1}/${uris.size} enviado"
                }
            }
            activeSequenceRunnables.add(runnable)
            mainHandler.postDelayed(runnable, index * intervalMs)
        }
        result.success("Sequência iniciada: ${uris.size} prints a cada ${intervalMs}ms.")
    }

    private fun enqueuePhotoUri(uri: Uri, attempt: Int, onDone: (Boolean) -> Unit) {
        if (ocrExecutor.isShutdown) {
            onDone(false)
            return
        }
        ocrExecutor.execute {
            var bitmap: Bitmap? = null
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
                    runOnMain { onDone(false) }
                    return@execute
                }
                val source = ImageDecoder.createSource(contentResolver, uri)
                val decoded = ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                    decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                    val longest = maxOf(info.size.width, info.size.height)
                    if (longest > 2560) {
                        decoder.setTargetSize(
                            (info.size.width * 2560L / longest).toInt().coerceAtLeast(1),
                            (info.size.height * 2560L / longest).toInt().coerceAtLeast(1),
                        )
                    }
                }
                bitmap = decoded
                if (!canReadPhotos()) {
                    safeRecycle(decoded)
                    runOnMain { onDone(false) }
                    return@execute
                }
                diagnostics.record("GooglePhotos", "ocr_screenshot_success")
                val enq = coordinator.submitCapture(
                    platformHint = "GooglePhotos",
                    source = OfferCaptureSource.GOOGLE_PHOTOS,
                    displayId = Display.DEFAULT_DISPLAY,
                    attempt = attempt,
                    payload = decoded,
                    onRelease = { safeRecycle(decoded) },
                )
                runOnMain { onDone(enq.accepted) }
            } catch (_: Exception) {
                bitmap?.let(::safeRecycle)
                diagnostics.photoStatus = "Não foi possível abrir a imagem"
                diagnostics.record("GooglePhotos", "ocr_start_failure")
                runOnMain { onDone(false) }
            }
        }
    }

    private fun executeSimulatedScenario(scenario: String, result: MethodChannel.Result) {
        cancelScheduledSimulations()
        simulationCanceled.set(false)
        rideOfferDuplicateGuard.clearSource(OfferCaptureSource.SIMULATION)

        val uber2020 = mapOf<String, Any>(
            "platform_name" to "Uber",
            "app" to "Uber",
            "valor_bruto" to "R$ 20,20",
            "km_total" to 6.6,
            "minutos_total" to 18,
            "avaliacao" to "4,89",
            "origin_address" to "Rua Caetana Gatti, Colônia do Marçal, São João del Rei",
            "destination_address" to "Avenida Presidente Castelo Branco, Tiradentes",
            "pickup_km" to 2.2,
            "pickup_minutes" to 7,
            "trip_km" to 4.4,
            "trip_minutes" to 11,
        )
        val n99 = mapOf<String, Any>(
            "platform_name" to "99",
            "app" to "99",
            "valor_bruto" to "R$ 15,80",
            "km_total" to 6.5,
            "minutos_total" to 20,
            "avaliacao" to "4,92",
            "origin_address" to "Rua da Prata, 100 - Centro",
            "destination_address" to "Av. Leite de Castro, 50 - Fábricas",
        )
        val moveSj = mapOf<String, Any>(
            "platform_name" to "MoveSj",
            "app" to "MoveSj",
            "valor_bruto" to "R$ 12,50",
            "km_total" to 8.0,
            "minutos_total" to 25,
            "avaliacao" to "4,70",
            "passenger_name" to "Simulacao",
            "origin_address" to "Av. Tancredo Neves, 120 - Centro",
            "destination_address" to "Rua Antonio Rocha, 88 - Senhor dos Montes",
        )
        val uberSecond = uber2020 + mapOf(
            "valor_bruto" to "R$ 24,90",
            "km_total" to 9.2,
            "minutos_total" to 22,
            "origin_address" to "Praça das Mercês, 40 - Centro",
            "destination_address" to "Rodoviária, São João del Rei",
        )

        val steps: List<Pair<Long, Map<String, Any>>> = when (scenario) {
            "uber_99" -> listOf(0L to uber2020, 450L to n99)
            "99_movesj" -> listOf(0L to n99, 450L to moveSj)
            "two_uber" -> listOf(0L to uber2020, 450L to uberSecond)
            "repeat_same" -> listOf(0L to uber2020, 450L to uber2020)
            else -> listOf(0L to uber2020, 350L to n99, 700L to moveSj)
        }

        val baseId = SystemClock.elapsedRealtime()
        steps.forEachIndexed { idx, (delay, payload) ->
            val runnable = Runnable {
                if (simulationCanceled.get() || !SettingsManager.shouldShowTrafficLight()) return@Runnable
                val platform = OfferIdentity.canonicalPlatform(payload["platform_name"]?.toString())
                processOffer(
                    offerData = payload,
                    lines = null,
                    source = OfferCaptureSource.SIMULATION,
                    captureId = baseId + idx,
                    classifiedPlatform = platform,
                )
            }
            activeSequenceRunnables.add(runnable)
            mainHandler.postDelayed(runnable, delay)
        }
        result.success("Simulação isolada iniciada ($scenario) · sem gerar receita real.")
    }

    private fun observeExternalNavigation(
        source: String,
        ocrLines: List<MoveSjParser.OcrLine>,
        height: Int,
    ): Boolean {
        val candidates = activePostOfferPlatforms(SystemClock.elapsedRealtime())
        if (candidates.isEmpty() || SystemClock.elapsedRealtime() < ownExternalNavUntil) return false
        return runCatching {
            val lines = ocrLines.map {
                PickupNavigation.Line(it.text, it.left, it.top, it.right, it.bottom)
            }
            val signal = PickupNavigation.detect(source, lines, height, candidatePlatforms = candidates)
                ?: return false
            runOnMain {
                if (connected !== this || !SettingsManager.shouldShowTrafficLight()) return@runOnMain
                runCatching { trip.navigation(signal) }
                    .onFailure { navigationErrors++ }
            }
            true
        }.getOrElse {
            navigationErrors++
            false
        }
    }

    private fun activePostOfferPlatforms(now: Long): List<String> =
        navigationUntil.entries
            .filter { (key, until) ->
                key != "GooglePhotos" && now < until && SettingsManager.isMonitoredAppEnabled(key)
            }
            .map { it.key }
            .sorted()

    private fun observeNavigation(
        source: String,
        ocrLines: List<MoveSjParser.OcrLine>,
        height: Int,
    ): Boolean {
        if (source == "99" && SystemClock.elapsedRealtime() >= (navigationUntil[source] ?: 0L)) return false
        return runCatching {
            val lines = ocrLines.map {
                PickupNavigation.Line(it.text, it.left, it.top, it.right, it.bottom)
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
                    enqueuePendingDetectedRide(this, data)
                    return@runCatching
                }

                val liveData = if (lines == null) data else runCatching {
                    data + OfferLegs.extract(data, lines)
                }.getOrElse { data + ("legs_error" to true) }
                val payload = if (fromPhotos) liveData + ("from_photos" to true) else liveData
                val diagApp = if (fromPhotos) "GooglePhotos" else OfferIdentity.canonicalPlatform(data["platform_name"]?.toString())

                currentChannel.invokeMethod(
                    "onRaceDetected",
                    payload,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            val saved = result == true
                            if (saved) diagnostics.recordSaved(diagApp)
                            if (fromPhotos) {
                                diagnostics.photoStatus = if (saved) "Oferta salva como pendente"
                                else "Oferta não salva. Confira se já está em Corridas."
                            }
                            if (saved && lines != null) {
                                val navKey = if (fromPhotos) "GooglePhotos" else OfferIdentity.canonicalPlatform(data["platform_name"]?.toString())
                                navigationUntil[navKey] = SystemClock.elapsedRealtime() + 90_000L
                            }
                        }

                        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                            enqueuePendingDetectedRide(this@ScreenReaderService, data)
                        }

                        override fun notImplemented() {
                            enqueuePendingDetectedRide(this@ScreenReaderService, data)
                        }
                    },
                )
            }.onFailure {
                enqueuePendingDetectedRide(this, data)
            }
        }
    }

    private fun isSupportedRidePackage(packageName: String): Boolean =
        uberDriverPackages.contains(packageName) ||
            ninetyNineDriverPackages.contains(packageName) ||
            packageName == moveSjDriverPackage ||
            packageName == meLevaSjDriverPackage ||
            packageName == googlePhotosPackage ||
            externalNavPackages.contains(packageName)

    private fun isRelevantMonitoredPackage(packageName: String): Boolean = when {
        packageName == moveSjDriverPackage -> SettingsManager.isMonitoredAppEnabled("MoveSj")
        packageName == meLevaSjDriverPackage -> SettingsManager.isMonitoredAppEnabled("MeLevaSJ")
        packageName == googlePhotosPackage -> SettingsManager.isMonitoredAppEnabled("GooglePhotos")
        ninetyNineDriverPackages.contains(packageName) -> SettingsManager.isMonitoredAppEnabled("99")
        uberDriverPackages.contains(packageName) -> SettingsManager.isMonitoredAppEnabled("Uber")
        externalNavPackages.contains(packageName) -> {
            val now = SystemClock.elapsedRealtime()
            now >= ownExternalNavUntil && activePostOfferPlatforms(now).isNotEmpty()
        }
        else -> false
    }

    private fun resolveAppKey(packageName: String): String? = when {
        packageName == moveSjDriverPackage -> "MoveSj"
        packageName == meLevaSjDriverPackage -> "MeLevaSJ"
        packageName == googlePhotosPackage -> "GooglePhotos"
        packageName == wazePackage -> "Waze"
        packageName == googleMapsPackage -> "GoogleMaps"
        ninetyNineDriverPackages.contains(packageName) -> "99"
        uberDriverPackages.contains(packageName) -> "Uber"
        else -> null
    }

    private fun diagnosticApp(source: OfferCaptureSource, platform: String): String =
        if (source == OfferCaptureSource.GOOGLE_PHOTOS) "GooglePhotos" else OfferIdentity.canonicalPlatform(platform)

    private fun canReadPhotos() = !selectingPhoto &&
        connected === this &&
        hasDisclosureConsent(this) &&
        SettingsManager.shouldShowTrafficLight() &&
        SettingsManager.shouldKeepRuntimeActive() &&
        SettingsManager.isMonitoredAppEnabled("GooglePhotos")

    private fun isMeaningfulOffer(offerData: Map<String, Any>): Boolean {
        val priceCents = OfferPriceParser.toCents(offerData["valor_bruto"]?.toString())
        val kmTotal = (offerData["km_total"] as? Number)?.toDouble() ?: 0.0
        val minTotal = (offerData["minutos_total"] as? Number)?.toInt() ?: 0
        return priceCents > 0 && (kmTotal > 0.0 || minTotal > 0)
    }

    private fun hasValidPassengerName(offerData: Map<String, Any>): Boolean {
        val passengerName = normalizeFingerprintValue(offerData["passenger_name"]?.toString())
        if (passengerName.isBlank()) return false
        val appKey = normalizeFingerprintValue(offerData["platform_name"]?.toString())
        val blocked = setOf(
            "app", "cliente", "clientenaoinformado", "corrida",
            "direcao", "direcaofinanceira", "move", "movesj", "motorista", "passageiro",
        )
        return passengerName !in blocked && passengerName != appKey
    }

    private fun normalizeFingerprintValue(value: String?): String {
        if (value.isNullOrBlank()) return ""
        return Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
            .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")
            .lowercase()
            .replace(" ", "")
    }

    private fun normalizedText(value: String?): String {
        if (value.isNullOrBlank()) return ""
        return Normalizer.normalize(value, Normalizer.Form.NFD)
            .replace("\\p{InCombiningDiacriticalMarks}+".toRegex(), "")
            .lowercase()
    }

    private fun filterOwnOverlayLines(
        rawLines: List<MoveSjParser.OcrLine>,
        imageWidth: Int,
        imageHeight: Int,
    ): List<MoveSjParser.OcrLine> {
        val screenRects = buildList {
            floatingOverlay?.currentWindowBounds()?.let(::add)
            trip.currentWindowBounds()?.let(::add)
            addAll(AppBubbleService.currentOverlayBounds())
        }
        if (screenRects.isEmpty()) return rawLines
        val (screenWidth, screenHeight) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = getSystemService(WindowManager::class.java).currentWindowMetrics.bounds
            bounds.width() to bounds.height()
        } else {
            resources.displayMetrics.widthPixels to resources.displayMetrics.heightPixels
        }
        val scaled = screenRects.map { rect ->
            OverlayLineFilter.scale(
                ScreenBounds(rect.left, rect.top, rect.right, rect.bottom),
                screenWidth = screenWidth,
                screenHeight = screenHeight,
                imageWidth = imageWidth,
                imageHeight = imageHeight,
            )
        }
        return OverlayLineFilter.filter(rawLines, scaled)
    }

    private fun isExpiredRideRequestOcrText(rawText: String, lines: List<String>): Boolean {
        val norm = normalizedText(listOf(rawText, lines.joinToString(" ")).joinToString(" "))
        return norm.contains("infelizmente o tempo para aceitar") && norm.contains("solicitacao expirou")
    }

    private fun screenshotToBitmap(screenshot: ScreenshotResult): Bitmap? = try {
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

    private fun safeRecycle(bitmap: Bitmap) {
        runCatching {
            if (!bitmap.isRecycled) bitmap.recycle()
        }
    }

    private fun estimateRoute(originAddress: String, destinationAddress: String, apiKey: String): Pair<Double, Int>? {
        for (origin in googleRouteQueries(originAddress)) {
            for (destination in googleRouteQueries(destinationAddress)) {
                val responseJson = runCatching { postRoutesRequest(origin, destination, apiKey) }.getOrNull() ?: continue
                val routes = responseJson.optJSONArray("routes") ?: continue
                if (routes.length() == 0) continue
                val route = routes.optJSONObject(0) ?: continue
                val distanceMeters = route.optDouble("distanceMeters", -1.0)
                val durationSeconds = route.optString("duration").trim().removeSuffix("s").toDoubleOrNull() ?: -1.0
                if (distanceMeters > 0.0 && durationSeconds > 0.0) {
                    return Pair(distanceMeters / 1000.0, (durationSeconds / 60.0).toInt().coerceAtLeast(1))
                }
            }
        }
        return null
    }

    private fun postRoutesRequest(origin: String, destination: String, apiKey: String): JSONObject? {
        val connection = URL("https://routes.googleapis.com/directions/v2:computeRoutes").openConnection() as HttpURLConnection
        return try {
            val payload = JSONObject()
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
            connection.setRequestProperty("X-Goog-FieldMask", "routes.distanceMeters,routes.duration")
            connection.outputStream.use { it.write(payload.toString().toByteArray(Charsets.UTF_8)) }
            if (connection.responseCode !in 200..299) null
            else JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
        } finally {
            connection.disconnect()
        }
    }

    private fun googleRouteQueries(address: String): List<String> {
        val normalized = normalizeAddress(address)
        val parts = normalized.split(Regex("\\s+-\\s+")).map { it.trim() }.filter { it.isNotEmpty() }
        val streetIndex = parts.indexOfFirst {
            Regex("^(Rua|Avenida|Av\\.|R\\.|Travessa|Praca)\\b", RegexOption.IGNORE_CASE).containsMatchIn(it)
        }
        val streetCandidate = if (streetIndex < 0) normalized else parts.drop(streetIndex).joinToString(", ")
        val establishmentCandidate = parts.firstOrNull().orEmpty()
        fun query(a: String) = if (a.lowercase().contains("brasil")) a else "$a, Sao Joao del Rei, MG, Brasil"
        return listOf(query(normalized), query(streetCandidate), query(establishmentCandidate))
            .filter { it.isNotBlank() }.distinct()
    }

    private fun normalizeAddress(address: String): String = address
        .replace("\n", " ")
        .replace(Regex("\\s+"), " ")
        .replace(Regex("\\bAv\\.\\s*", RegexOption.IGNORE_CASE), "Avenida ")
        .replace(Regex("\\bR\\.\\s*", RegexOption.IGNORE_CASE), "Rua ")
        .replace(Regex("\\bPca\\.\\s*", RegexOption.IGNORE_CASE), "Praca ")
        .trim()

    private fun runOnMain(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else mainHandler.post(action)
    }

    private fun logLockscreenMessage(stage: String, extra: Map<String, Any?> = emptyMap()) {
        if (!isDebugBuild()) return
        Log.d(logTag, "$lockLogPrefix stage=$stage ${extra.entries.joinToString(" ") { "${it.key}=${it.value}" }}")
    }

    private fun isDebugBuild(): Boolean = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

    override fun onInterrupt() {
        pauseAllProcessing()
        floatingOverlay?.hide()
        logLockscreenMessage("service_interrupt")
    }

    override fun onDestroy() {
        trip.hide()
        floatingOverlay?.hide()
        pauseAllProcessing()
        coordinator.shutdown()
        sharedRecognizer?.let { runCatching { it.close() } }
        sharedRecognizer = null
        if (connected === this) connected = null
        ocrExecutor.shutdownNow()
        routeExecutor.shutdownNow()
        super.onDestroy()
    }
}
