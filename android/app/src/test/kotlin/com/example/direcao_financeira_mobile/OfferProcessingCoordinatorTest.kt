package com.example.direcao_financeira_mobile

import org.junit.Assert.*
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class OfferProcessingCoordinatorTest {
    @Test
    fun `Uber e 99 simultaneas sao processadas independentemente sem uma cancelar a outra`() {
        val now = AtomicInteger(1000)
        val accepted = CopyOnWriteArrayList<String>()
        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(clockMs = { now.get().toLong() }),
            maxConcurrency = 1,
            timeoutMs = 2_000L,
            clockMs = { now.get().toLong() },
            scheduleTimeout = { _, _ -> },
            cancelTimeout = { },
            dispatch = { runnable -> runnable.run() },
            recognize = { task, callback ->
                callback.onRecognized(
                    recognizedPlatform = task.platformHint,
                    offerData = mapOf(
                        "platform_name" to task.platformHint,
                        "valor_bruto" to "R$ 20,00",
                    ),
                    lines = emptyList(),
                )
            },
            onOfferAccepted = { offer ->
                accepted.add("${offer.platform}#${offer.captureId}")
            },
        )

        val r1 = coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "u1") {}
        val r2 = coordinator.submitCapture("99", OfferCaptureSource.LIVE, 0, 1, "n1") {}
        val r3 = coordinator.submitCapture("MoveSj", OfferCaptureSource.LIVE, 0, 1, "m1") {}

        assertTrue(r1.accepted)
        assertTrue(r2.accepted)
        assertTrue(r3.accepted)
        assertEquals(3, accepted.size)
        assertEquals(setOf("Uber", "99", "MoveSj"), accepted.map { it.substringBefore('#') }.toSet())
    }

    @Test
    fun `captura durante OCR em andamento fica na fila e e processada ao liberar slot`() {
        var now = 1_000L
        val callbacks = mutableMapOf<Long, RecognitionCallback>()
        val accepted = mutableListOf<Pair<Long, String>>()
        val releases = mutableListOf<Long>()
        val started = mutableListOf<Long>()

        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(clockMs = { now }),
            maxConcurrency = 1,
            timeoutMs = 5_000L,
            clockMs = { now },
            scheduleTimeout = { _, _ -> },
            cancelTimeout = { },
            dispatch = { it.run() },
            recognize = { task, callback ->
                started.add(task.captureId)
                callbacks[task.captureId] = callback
            },
            onOfferAccepted = { offer ->
                accepted.add(offer.captureId to offer.platform)
            },
        )

        val first = coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "u") {
            releases.add(1)
        }
        val second = coordinator.submitCapture("99", OfferCaptureSource.LIVE, 0, 1, "n") {
            releases.add(2)
        }

        assertEquals(listOf(first.captureId), started)
        assertEquals(1, coordinator.queuedCount("99"))

        now = 1_150L
        callbacks.getValue(first.captureId).onRecognized(
            "Uber",
            mapOf("platform_name" to "Uber", "valor_bruto" to "R$ 20,20"),
            emptyList(),
        )
        assertEquals(listOf(first.captureId, second.captureId), started)
        assertEquals(listOf(1L), releases)

        now = 1_300L
        callbacks.getValue(second.captureId).onRecognized(
            "99",
            mapOf("platform_name" to "99", "valor_bruto" to "R$ 15,80"),
            emptyList(),
        )
        assertEquals(listOf(1L, 2L), releases)
        assertEquals(listOf(first.captureId to "Uber", second.captureId to "99"), accepted)
    }

    @Test
    fun `callback atrasado da mesma plataforma apos timeout ou captura mais recente e descartado`() {
        var now = 1_000L
        val callbacks = mutableMapOf<Long, RecognitionCallback>()
        val timeouts = mutableMapOf<Long, Runnable>()
        val accepted = mutableListOf<String>()
        val staleDrops = mutableListOf<Long>()
        val released = AtomicInteger(0)

        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(clockMs = { now }),
            maxConcurrency = 1,
            timeoutMs = 1_000L,
            clockMs = { now },
            scheduleTimeout = { id, r -> timeouts[id] = r },
            cancelTimeout = { id -> timeouts.remove(id) },
            dispatch = { it.run() },
            recognize = { task, callback -> callbacks[task.captureId] = callback },
            onOfferAccepted = { offer -> accepted.add(offer.offerData["valor_bruto"].toString()) },
            onDiscard = { task, reason ->
                if (reason.contains("stale")) staleDrops.add(task.captureId)
            },
        )

        val oldReq = coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "old") {
            released.incrementAndGet()
        }
        val nextReq = coordinator.submitCapture("99", OfferCaptureSource.LIVE, 0, 1, "99") {
            released.incrementAndGet()
        }

        // Old Uber hangs and hits watchdog timeout -> 99 must immediately proceed.
        now = 2_001L
        timeouts.getValue(oldReq.captureId).run()
        assertNotNull(callbacks[nextReq.captureId])

        callbacks.getValue(nextReq.captureId).onRecognized(
            "99",
            mapOf("platform_name" to "99", "valor_bruto" to "R$ 15,80"),
            emptyList(),
        )
        // Late callback from timed-out Uber must be ignored and must not double-release.
        callbacks.getValue(oldReq.captureId).onRecognized(
            "Uber",
            mapOf("platform_name" to "Uber", "valor_bruto" to "R$ 99,99"),
            emptyList(),
        )

        assertEquals(listOf("R$ 15,80"), accepted)
        assertEquals(listOf(oldReq.captureId), staleDrops)
        assertEquals(2, released.get())
    }

    @Test
    fun `troca de app antes da captura usa plataforma real da imagem e nao o pacote de origem`() {
        val accepted = mutableListOf<String>()
        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(),
            maxConcurrency = 1,
            timeoutMs = 2_000L,
            scheduleTimeout = { _, _ -> },
            cancelTimeout = { },
            dispatch = { it.run() },
            recognize = { _, callback ->
                // Originating event said Uber, actual image was a 99 offer!
                callback.onRecognized(
                    recognizedPlatform = "99",
                    offerData = mapOf("platform_name" to "99", "valor_bruto" to "R$ 15,80"),
                    lines = emptyList(),
                )
            },
            onOfferAccepted = { offer ->
                accepted.add(offer.platform)
            },
        )

        coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "frame") {}
        assertEquals(listOf("99"), accepted)
    }

    @Test
    fun `fila cheia se recupera apos concluir itens em processamento`() {
        val callbacks = mutableMapOf<Long, RecognitionCallback>()
        val accepted = mutableListOf<Long>()
        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(maxPerPlatform = 2, maxTotal = 2),
            maxConcurrency = 1,
            timeoutMs = 2_000L,
            scheduleTimeout = { _, _ -> },
            cancelTimeout = { },
            dispatch = { it.run() },
            recognize = { task, cb -> callbacks[task.captureId] = cb },
            onOfferAccepted = { accepted.add(it.captureId) },
        )

        val r1 = coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "1") {}
        val r2 = coordinator.submitCapture("99", OfferCaptureSource.LIVE, 0, 1, "2") {}
        val r3 = coordinator.submitCapture("MoveSj", OfferCaptureSource.LIVE, 0, 1, "3") {}

        assertTrue(r1.accepted && r2.accepted && r3.accepted)
        callbacks.getValue(r1.captureId).onNoOffer("none")
        callbacks.getValue(r2.captureId).onRecognized("99", mapOf("platform_name" to "99"), emptyList())
        callbacks.getValue(r3.captureId).onRecognized("MoveSj", mapOf("platform_name" to "MoveSj"), emptyList())

        // After draining, coordinator must accept new work cleanly.
        val r4 = coordinator.submitCapture("Uber", OfferCaptureSource.LIVE, 0, 1, "4") {}
        assertTrue(r4.accepted)
        callbacks.getValue(r4.captureId).onRecognized("Uber", mapOf("platform_name" to "Uber"), emptyList())
        assertEquals(listOf(r2.captureId, r3.captureId, r4.captureId), accepted)
    }

    @Test
    fun `submissoes concorrentes de multiplas threads geram IDs unicos e liberam tudo`() {
        val released = AtomicInteger(0)
        val accepted = CopyOnWriteArrayList<Long>()
        val done = CountDownLatch(3)
        val coordinator = OfferProcessingCoordinator<String>(
            queue = OfferCaptureQueue(maxPerPlatform = 5, maxTotal = 15),
            maxConcurrency = 1,
            timeoutMs = 5_000L,
            scheduleTimeout = { _, _ -> },
            cancelTimeout = { },
            dispatch = { it.run() },
            recognize = { task, cb ->
                cb.onRecognized(
                    task.platformHint,
                    mapOf("platform_name" to task.platformHint, "valor_bruto" to "R$ 10,00"),
                    emptyList(),
                )
            },
            onOfferAccepted = {
                accepted.add(it.captureId)
                if (accepted.size >= 3) {
                    repeat(3) { done.countDown() }
                }
            },
        )

        val platforms = listOf("Uber", "99", "MoveSj")
        val threads = platforms.map { p ->
            Thread {
                coordinator.submitCapture(p, OfferCaptureSource.LIVE, 0, 1, p) {
                    released.incrementAndGet()
                }
            }
        }
        threads.forEach { it.start() }
        threads.forEach { it.join() }

        assertTrue(done.await(3, TimeUnit.SECONDS))
        assertEquals(3, accepted.toSet().size)
        assertEquals(3, released.get())
    }
}
