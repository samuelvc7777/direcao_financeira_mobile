package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test

class OfferCaptureQueueTest {
    private var now = 1_000L

    private fun task(
        id: Long,
        platform: String,
        source: OfferCaptureSource = OfferCaptureSource.LIVE,
        priority: Int = 0,
        capturedAt: Long = now,
        released: MutableList<Long> = mutableListOf(),
    ) = CaptureTask(
        captureId = id,
        platformHint = platform,
        source = source,
        displayId = 0,
        attempt = 1,
        capturedAtElapsedMs = capturedAt,
        enqueuedAtElapsedMs = capturedAt,
        priority = priority,
        payload = "frame-$id",
        onRelease = { released.add(id) },
    )

    @Test
    fun `filas independentes distribuem de forma justa sem monopolio da Uber`() {
        val queue = OfferCaptureQueue<String>(
            maxPerPlatform = 3,
            maxTotal = 12,
            maxAgeMs = 6_000L,
            clockMs = { now },
        )
        val released = mutableListOf<Long>()

        assertTrue(queue.enqueue(task(1, "Uber", released = released)).accepted)
        assertTrue(queue.enqueue(task(2, "Uber", released = released)).accepted)
        assertTrue(queue.enqueue(task(3, "Uber", released = released)).accepted)
        assertTrue(queue.enqueue(task(4, "99", released = released)).accepted)
        assertTrue(queue.enqueue(task(5, "MoveSj", released = released)).accepted)
        assertTrue(queue.enqueue(task(6, "MeLevaSJ", released = released)).accepted)

        val order = buildList {
            while (true) {
                val next = queue.pollNext() ?: break
                add(next.platformHint to next.captureId)
            }
        }

        val firstRoundPlatforms = order.take(4).map { it.first }.toSet()
        assertEquals(setOf("Uber", "99", "MoveSj", "MeLevaSJ"), firstRoundPlatforms)
        assertEquals(6, order.size)
        assertTrue(released.isEmpty())
    }

    @Test
    fun `fila cheia da mesma plataforma descarta mais antigo e libera recurso sem afetar outras`() {
        val discards = mutableListOf<Pair<Long, String>>()
        val released = mutableListOf<Long>()
        val queue = OfferCaptureQueue<String>(
            maxPerPlatform = 2,
            maxTotal = 6,
            maxAgeMs = 6_000L,
            clockMs = { now },
            onDiscard = { t, reason ->
                discards.add(t.captureId to reason)
                t.releaseOnce()
            },
        )

        queue.enqueue(task(1, "99", released = released))
        queue.enqueue(task(2, "Uber", released = released))
        queue.enqueue(task(3, "Uber", released = released))
        val overflow = queue.enqueue(task(4, "Uber", released = released))

        assertTrue(overflow.accepted)
        assertEquals(listOf(2L to "queue_full_platform"), discards)
        assertEquals(listOf(2L), released)

        val remainingIds = generateSequence { queue.pollNext()?.captureId }.toList()
        assertTrue(remainingIds.containsAll(listOf(1L, 3L, 4L)))
    }

    @Test
    fun `captura expirada na fila e descartada com motivo e liberacao`() {
        val discards = mutableListOf<Pair<Long, String>>()
        val released = mutableListOf<Long>()
        val queue = OfferCaptureQueue<String>(
            maxPerPlatform = 3,
            maxTotal = 8,
            maxAgeMs = 1_500L,
            clockMs = { now },
            onDiscard = { t, reason ->
                discards.add(t.captureId to reason)
                t.releaseOnce()
            },
        )

        queue.enqueue(task(1, "Uber", capturedAt = 1_000L, released = released))
        now = 2_800L
        queue.enqueue(task(2, "99", capturedAt = 2_800L, released = released))

        val next = queue.pollNext()
        assertEquals(2L, next?.captureId)
        assertEquals(listOf(1L to "expired_in_queue"), discards)
        assertEquals(listOf(1L), released)
    }

    @Test
    fun `simulacao Google Photos nao expulsa ofertas reais quando fila global esta cheia`() {
        val discards = mutableListOf<Pair<Long, String>>()
        val released = mutableListOf<Long>()
        val queue = OfferCaptureQueue<String>(
            maxPerPlatform = 3,
            maxTotal = 2,
            maxAgeMs = 6_000L,
            clockMs = { now },
            onDiscard = { t, reason ->
                discards.add(t.captureId to reason)
                t.releaseOnce()
            },
        )

        queue.enqueue(task(1, "Uber", source = OfferCaptureSource.LIVE, released = released))
        queue.enqueue(task(2, "99", source = OfferCaptureSource.LIVE, released = released))
        val photo = queue.enqueue(
            task(3, "GooglePhotos", source = OfferCaptureSource.GOOGLE_PHOTOS, released = released),
        )

        assertFalse(photo.accepted)
        assertEquals("queue_full_simulation_isolated", photo.discardReason)
        assertEquals(listOf(3L), released)
        assertEquals(2, queue.size())
    }
}
