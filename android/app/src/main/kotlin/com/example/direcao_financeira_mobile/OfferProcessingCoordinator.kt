package com.example.direcao_financeira_mobile

import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

data class ProcessedOffer(
    val captureId: Long,
    val platform: String,
    val source: OfferCaptureSource,
    val displayId: Int,
    val attempt: Int,
    val offerData: Map<String, Any>,
    val lines: List<String>,
    val queueWaitMs: Long,
    val ocrDurationMs: Long,
    val platformHint: String = platform,
)

interface RecognitionCallback {
    fun onRecognized(
        recognizedPlatform: String,
        offerData: Map<String, Any>,
        lines: List<String>,
    )
    fun onNoOffer(reason: String, shouldRetry: Boolean = false)
    fun onFailure(reason: String, error: Throwable? = null, shouldRetry: Boolean = false)
}

/**
 * Central coordinator separating capture enqueue from bounded OCR execution.
 * Enforces fairness, per-task timeouts, resource release, and stale-callback rejection.
 */
class OfferProcessingCoordinator<T>(
    private val queue: OfferCaptureQueue<T>,
    private val maxConcurrency: Int = 1,
    private val timeoutMs: Long = 8_000L,
    private val clockMs: () -> Long = { System.nanoTime() / 1_000_000L },
    private val scheduleTimeout: (Long, Runnable) -> Unit,
    private val cancelTimeout: (Long) -> Unit,
    private val dispatch: (Runnable) -> Unit,
    private val recognize: (CaptureTask<T>, RecognitionCallback) -> Unit,
    private val onOfferAccepted: (ProcessedOffer) -> Unit,
    private val onNoOffer: (CaptureTask<T>, String, Boolean, Long, Long) -> Unit = { _, _, _, _, _ -> },
    private val onFailure: (CaptureTask<T>, String, Throwable?, Boolean) -> Unit = { _, _, _, _ -> },
    private val onTimeout: (CaptureTask<T>) -> Unit = {},
    private val onDiscard: (CaptureTask<T>, String) -> Unit = { _, _ -> },
) {
    private val lock = Any()
    private val nextCaptureId = AtomicLong(1L)
    private val inFlight = mutableMapOf<Long, InFlight<T>>()
    private val latestAcceptedCaptureByLane = mutableMapOf<String, Long>()
    private val isShuttingDown = AtomicBoolean(false)

    private data class InFlight<T>(
        val task: CaptureTask<T>,
        val startedAtMs: Long,
        val queueWaitMs: Long,
    )

    fun submitCapture(
        platformHint: String,
        source: OfferCaptureSource,
        displayId: Int,
        attempt: Int,
        payload: T,
        priority: Int = 0,
        capturedAtElapsedMs: Long = clockMs(),
        onRelease: () -> Unit,
    ): EnqueueResult {
        val captureId = nextCaptureId.getAndIncrement()
        val task = CaptureTask(
            captureId = captureId,
            platformHint = platformHint,
            source = source,
            displayId = displayId,
            attempt = attempt,
            capturedAtElapsedMs = capturedAtElapsedMs,
            enqueuedAtElapsedMs = clockMs(),
            priority = priority,
            payload = payload,
            onRelease = onRelease,
        )
        if (isShuttingDown.get()) {
            onDiscard(task, "coordinator_shutdown")
            task.releaseOnce()
            return EnqueueResult(false, captureId, "coordinator_shutdown")
        }
        val result = queue.enqueue(task)
        if (result.accepted) {
            drain()
        }
        return result
    }

    fun queuedCount(platform: String? = null, source: OfferCaptureSource? = null): Int =
        if (platform == null) queue.size() else queue.sizeForPlatform(platform, source)

    fun inFlightCount(): Int = synchronized(lock) { inFlight.size }

    fun queuedByPlatform(): Map<String, Int> = queue.countsByPlatform()

    fun cancelSource(source: OfferCaptureSource) {
        queue.clearSource(source, "source_disabled")
        val canceled = mutableListOf<InFlight<T>>()
        synchronized(lock) {
            val iterator = inFlight.entries.iterator()
            while (iterator.hasNext()) {
                val entry = iterator.next().value
                if (entry.task.source == source) {
                    iterator.remove()
                    canceled.add(entry)
                }
            }
        }
        canceled.forEach { entry ->
            cancelTimeout(entry.task.captureId)
            onDiscard(entry.task, "source_disabled")
            entry.task.releaseOnce()
        }
        drain()
    }

    fun cancelAll() {
        queue.clear("service_paused")
        val canceled = mutableListOf<InFlight<T>>()
        synchronized(lock) {
            canceled.addAll(inFlight.values)
            inFlight.clear()
        }
        canceled.forEach { entry ->
            cancelTimeout(entry.task.captureId)
            onDiscard(entry.task, "service_paused")
            entry.task.releaseOnce()
        }
    }

    fun shutdown() {
        isShuttingDown.set(true)
        cancelAll()
    }

    fun drain() {
        while (!isShuttingDown.get()) {
            val taskToRun: CaptureTask<T>?
            val entry: InFlight<T>?
            synchronized(lock) {
                if (inFlight.size >= maxConcurrency) return
                val next = queue.pollNext() ?: return
                val now = clockMs()
                val queueWaitMs = (now - next.enqueuedAtElapsedMs).coerceAtLeast(0L)
                val created = InFlight(next, now, queueWaitMs)
                inFlight[next.captureId] = created
                taskToRun = next
                entry = created
            }

            if (taskToRun != null && entry != null) {
                val timeoutRunnable = Runnable { handleTimeout(taskToRun.captureId) }
                scheduleTimeout(taskToRun.captureId, timeoutRunnable)
                val callback = buildCallback(taskToRun)
                dispatch(
                    Runnable {
                        try {
                            recognize(taskToRun, callback)
                        } catch (error: Throwable) {
                            callback.onFailure("recognize_throw", error, false)
                        }
                    },
                )
            }
        }
    }

    private fun handleTimeout(captureId: Long) {
        val timedOut: InFlight<T>?
        synchronized(lock) {
            timedOut = inFlight.remove(captureId)
        }
        if (timedOut == null) return
        timedOut.task.releaseOnce()
        onTimeout(timedOut.task)
        onDiscard(timedOut.task, "timeout")
        drain()
    }

    private fun buildCallback(task: CaptureTask<T>): RecognitionCallback = object : RecognitionCallback {
        override fun onRecognized(
            recognizedPlatform: String,
            offerData: Map<String, Any>,
            lines: List<String>,
        ) {
            val completed: InFlight<T>?
            val staleSuperseded: Boolean
            val canonicalPlatform = OfferIdentity.canonicalPlatform(recognizedPlatform)
            val laneKey = "${task.source.code}:$canonicalPlatform"
            synchronized(lock) {
                completed = inFlight.remove(task.captureId)
                if (completed == null) {
                    staleSuperseded = false
                } else {
                    val lastAccepted = latestAcceptedCaptureByLane[laneKey] ?: 0L
                    staleSuperseded = task.captureId < lastAccepted
                    if (!staleSuperseded) {
                        latestAcceptedCaptureByLane[laneKey] = task.captureId
                    }
                }
            }
            cancelTimeout(task.captureId)
            task.releaseOnce()
            if (completed == null) {
                onDiscard(task, "stale_callback")
                return
            }
            if (staleSuperseded) {
                onDiscard(task, "stale_superseded")
                drain()
                return
            }
            val ocrDurationMs = (clockMs() - completed.startedAtMs).coerceAtLeast(0L)
            onOfferAccepted(
                ProcessedOffer(
                    captureId = task.captureId,
                    platform = canonicalPlatform,
                    source = task.source,
                    displayId = task.displayId,
                    attempt = task.attempt,
                    offerData = offerData,
                    lines = lines,
                    queueWaitMs = completed.queueWaitMs,
                    ocrDurationMs = ocrDurationMs,
                    platformHint = task.platformHint,
                ),
            )
            drain()
        }

        override fun onNoOffer(reason: String, shouldRetry: Boolean) {
            val completed: InFlight<T>?
            synchronized(lock) {
                completed = inFlight.remove(task.captureId)
            }
            cancelTimeout(task.captureId)
            task.releaseOnce()
            if (completed == null) {
                onDiscard(task, "stale_callback")
                return
            }
            val ocrDurationMs = (clockMs() - completed.startedAtMs).coerceAtLeast(0L)
            onNoOffer(task, reason, shouldRetry, completed.queueWaitMs, ocrDurationMs)
            drain()
        }

        override fun onFailure(reason: String, error: Throwable?, shouldRetry: Boolean) {
            val completed: InFlight<T>?
            synchronized(lock) {
                completed = inFlight.remove(task.captureId)
            }
            cancelTimeout(task.captureId)
            task.releaseOnce()
            if (completed == null) {
                onDiscard(task, "stale_callback")
                return
            }
            onFailure(task, reason, error, shouldRetry)
            drain()
        }
    }
}
