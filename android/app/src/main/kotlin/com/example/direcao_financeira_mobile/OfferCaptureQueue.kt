package com.example.direcao_financeira_mobile

import java.util.concurrent.atomic.AtomicBoolean

data class CaptureTask<T>(
    val captureId: Long,
    val platformHint: String,
    val source: OfferCaptureSource,
    val displayId: Int,
    val attempt: Int,
    val capturedAtElapsedMs: Long,
    val enqueuedAtElapsedMs: Long,
    val priority: Int = 0,
    val payload: T,
    private val onRelease: () -> Unit = {},
) {
    private val released = AtomicBoolean(false)

    val laneKey: String
        get() = "${source.code}:$platformHint"

    fun releaseOnce() {
        if (released.compareAndSet(false, true)) {
            onRelease()
        }
    }
}

data class EnqueueResult(
    val accepted: Boolean,
    val captureId: Long,
    val discardReason: String? = null,
)

/**
 * Independent logical queues per (source, platform) with fair round-robin dequeue,
 * bounded memory, expiration pruning, and explicit release callbacks for captured bitmaps.
 */
class OfferCaptureQueue<T>(
    private val maxPerPlatform: Int = 3,
    private val maxTotal: Int = 8,
    private val maxAgeMs: Long = 6_000L,
    private val clockMs: () -> Long = { System.nanoTime() / 1_000_000L },
    private val onDiscard: (CaptureTask<T>, String) -> Unit = { task, _ -> task.releaseOnce() },
) {
    private val lanes = linkedMapOf<String, MutableList<CaptureTask<T>>>()
    private val laneOrder = mutableListOf<String>()
    private var roundRobinCursor = 0
    private val lock = Any()

    fun enqueue(task: CaptureTask<T>): EnqueueResult {
        val discarded = mutableListOf<Pair<CaptureTask<T>, String>>()
        val result: EnqueueResult
        synchronized(lock) {
            pruneExpiredLocked(clockMs(), discarded)
            val laneKey = task.laneKey
            val lane = lanes.getOrPut(laneKey) {
                laneOrder.add(laneKey)
                mutableListOf()
            }

            if (lane.size >= maxPerPlatform) {
                val evicted = lane.removeAt(0)
                discarded.add(evicted to "queue_full_platform")
            }

            val totalNow = lanes.values.sumOf { it.size }
            if (totalNow >= maxTotal) {
                if (task.source.isSimulation) {
                    discarded.add(task to "queue_full_simulation_isolated")
                    result = EnqueueResult(false, task.captureId, "queue_full_simulation_isolated")
                } else {
                    val simVictim = findOldestLocked { it.source.isSimulation }
                    if (simVictim != null) {
                        removeTaskLocked(simVictim)
                        discarded.add(simVictim to "evicted_for_live_offer")
                    } else {
                        val heaviestLane = lanes.entries
                            .filter { it.value.isNotEmpty() }
                            .maxWithOrNull(compareBy<Map.Entry<String, MutableList<CaptureTask<T>>>> { it.value.size }
                                .thenByDescending { it.value.first().enqueuedAtElapsedMs })
                            ?.key
                        val victim = heaviestLane?.let { lanes[it]?.removeAt(0) }
                        if (victim != null) {
                            discarded.add(victim to "queue_full_global")
                        }
                    }
                    lane.add(task)
                    result = EnqueueResult(true, task.captureId)
                }
            } else {
                lane.add(task)
                result = EnqueueResult(true, task.captureId)
            }
        }
        discarded.forEach { (item, reason) ->
            onDiscard(item, reason)
            item.releaseOnce()
        }
        return result
    }

    fun pollNext(): CaptureTask<T>? {
        val discarded = mutableListOf<Pair<CaptureTask<T>, String>>()
        val picked: CaptureTask<T>?
        synchronized(lock) {
            pruneExpiredLocked(clockMs(), discarded)
            if (laneOrder.isEmpty()) {
                picked = null
            } else {
                var selected: CaptureTask<T>? = null
                val startIndex = roundRobinCursor % laneOrder.size
                for (offset in 0 until laneOrder.size) {
                    val index = (startIndex + offset) % laneOrder.size
                    val key = laneOrder[index]
                    val lane = lanes[key] ?: continue
                    if (lane.isEmpty()) continue
                    val highestIndex = lane.indices.maxWith(
                        compareBy<Int> { lane[it].priority }
                            .thenByDescending { -lane[it].enqueuedAtElapsedMs },
                    )
                    selected = lane.removeAt(highestIndex)
                    roundRobinCursor = (index + 1) % laneOrder.size
                    break
                }
                picked = selected
            }
        }
        discarded.forEach { (item, reason) ->
            onDiscard(item, reason)
            item.releaseOnce()
        }
        return picked
    }

    fun size(): Int = synchronized(lock) { lanes.values.sumOf { it.size } }

    fun sizeForPlatform(platform: String, source: OfferCaptureSource? = null): Int = synchronized(lock) {
        lanes.entries
            .filter { (key, _) ->
                val matchesPlatform = key.substringAfter(':') == platform
                val matchesSource = source == null || key.startsWith("${source.code}:")
                matchesPlatform && matchesSource
            }
            .sumOf { it.value.size }
    }

    fun countsByPlatform(): Map<String, Int> = synchronized(lock) {
        val counts = linkedMapOf<String, Int>()
        lanes.forEach { (key, list) ->
            if (list.isNotEmpty()) {
                val platform = if (key.startsWith("${OfferCaptureSource.GOOGLE_PHOTOS.code}:")) {
                    "GooglePhotos"
                } else {
                    key.substringAfter(':')
                }
                counts[platform] = (counts[platform] ?: 0) + list.size
            }
        }
        counts
    }

    fun clearSource(source: OfferCaptureSource, reason: String = "source_cleared") {
        val discarded = mutableListOf<Pair<CaptureTask<T>, String>>()
        synchronized(lock) {
            lanes.entries.forEach { (key, list) ->
                if (key.startsWith("${source.code}:")) {
                    list.forEach { discarded.add(it to reason) }
                    list.clear()
                }
            }
        }
        discarded.forEach { (item, r) ->
            onDiscard(item, r)
            item.releaseOnce()
        }
    }

    fun clear(reason: String = "queue_cleared") {
        val discarded = mutableListOf<Pair<CaptureTask<T>, String>>()
        synchronized(lock) {
            lanes.values.forEach { list ->
                list.forEach { discarded.add(it to reason) }
                list.clear()
            }
        }
        discarded.forEach { (item, r) ->
            onDiscard(item, r)
            item.releaseOnce()
        }
    }

    private fun pruneExpiredLocked(nowMs: Long, discarded: MutableList<Pair<CaptureTask<T>, String>>) {
        lanes.values.forEach { list ->
            val iterator = list.iterator()
            while (iterator.hasNext()) {
                val item = iterator.next()
                if (nowMs - item.capturedAtElapsedMs > maxAgeMs) {
                    iterator.remove()
                    discarded.add(item to "expired_in_queue")
                }
            }
        }
    }

    private fun findOldestLocked(predicate: (CaptureTask<T>) -> Boolean): CaptureTask<T>? =
        lanes.values.flatten().filter(predicate).minByOrNull { it.enqueuedAtElapsedMs }

    private fun removeTaskLocked(target: CaptureTask<T>) {
        lanes[target.laneKey]?.remove(target)
    }
}
