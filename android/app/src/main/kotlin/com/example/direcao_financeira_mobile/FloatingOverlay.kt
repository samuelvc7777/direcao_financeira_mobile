package com.example.direcao_financeira_mobile

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import java.util.Locale
import kotlin.math.max

/**
 * Independent traffic light overlay window.
 * Preserves the classic single-offer layout when 1 offer is active and automatically switches
 * to a compact, non-flickering multi-offer comparison panel when 2+ offers are active.
 * Never interferes with AppBubbleService or ActiveRideOverlay.
 */
class FloatingOverlay(
    private val context: Context,
) {
    private val logTag = "DF-MoveSjDebug"
    private val lockLogPrefix = "LOCK_DEBUG"
    private val brLocale = Locale.forLanguageTag("pt-BR")

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var currentLayoutParams: WindowManager.LayoutParams? = null
    private var isShowing = false
    private var renderedMode: OfferOverlayMode = OfferOverlayMode.HIDDEN
    private var multiCollapsed = false
    private var layoutSignature: String? = null

    private val handler = Handler(Looper.getMainLooper())
    private val evaluator = OfferComparisonEvaluator(OfferEvaluationConfig.fromSettings())
    private val appIconCache = mutableMapOf<String, Drawable?>()
    private val expireRunnable = Runnable { refreshFromEvaluator() }
    private val progressRunnable = object : Runnable {
        override fun run() {
            val snap = evaluator.snapshot(SystemClock.elapsedRealtime())
            if (snap.mode == OfferOverlayMode.MULTI && !multiCollapsed && isShowing) {
                updateProgressBars(snap, SystemClock.elapsedRealtime())
                handler.postDelayed(this, 500L)
            }
        }
    }

    // Single-offer views (classic layout preserved).
    private var cardView: LinearLayout? = null
    private var metricsRow: LinearLayout? = null
    private val metricValueViews = mutableListOf<TextView>()
    private val metricBarViews = mutableListOf<View>()
    private val metricLabelViews = mutableListOf<TextView>()
    private var badgeTextView: TextView? = null
    private var signalTextView: TextView? = null
    private var summaryTextView: TextView? = null
    private var currentSingleOfferId: String? = null

    // Multi-offer views (in-place recycled rows to avoid flicker).
    private var multiCardView: LinearLayout? = null
    private var multiTitleView: TextView? = null
    private var multiExtraView: TextView? = null
    private var multiToggleView: TextView? = null
    private var multiRowsContainer: LinearLayout? = null
    private var multiCollapsedSummaryView: TextView? = null
    private val multiRowRefs = mutableListOf<MultiOfferRowViews>()

    private data class MultiOfferRowViews(
        val root: LinearLayout,
        val bar: View,
        val icon: ImageView,
        val iconFallback: TextView,
        val platformText: TextView,
        val bestBadge: TextView,
        val simBadge: TextView,
        val valueText: TextView,
        val metricsLine: TextView,
        val routeLine: TextView,
        val timerFill: View,
        val timerTrack: FrameLayout,
    )

    fun show(data: Map<String, Any>) {
        windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        evaluator.updateConfig(OfferEvaluationConfig.fromSettings())
        val now = SystemClock.elapsedRealtime()
        val snapshot = evaluator.addOrUpdate(data, now)
        debugLog("$lockLogPrefix overlay_show_called app=${data["platform_name"] ?: data["app"]} total=${snapshot.totalActive} mode=${snapshot.mode}")
        renderSnapshot(snapshot, now, animateEntry = !isShowing)
        scheduleNextExpiration(now)
    }

    fun removeOffer(localOfferId: String) {
        val now = SystemClock.elapsedRealtime()
        evaluator.removeById(localOfferId)
        val snapshot = evaluator.snapshot(now)
        if (snapshot.mode == OfferOverlayMode.HIDDEN) {
            hide()
        } else {
            renderSnapshot(snapshot, now, animateEntry = false)
            scheduleNextExpiration(now)
        }
    }

    fun removeOfferByMatch(
        platform: String,
        grossValueCents: Int,
        origin: String?,
        destination: String?,
        source: OfferCaptureSource? = null,
    ) {
        val now = SystemClock.elapsedRealtime()
        evaluator.removeByMatch(platform, grossValueCents, origin, destination, source)
        val snapshot = evaluator.snapshot(now)
        if (snapshot.mode == OfferOverlayMode.HIDDEN) {
            hide()
        } else {
            renderSnapshot(snapshot, now, animateEntry = false)
            scheduleNextExpiration(now)
        }
    }

    fun activeOfferCount(): Int = evaluator.snapshot(SystemClock.elapsedRealtime()).totalActive

    fun stateLabel(): String {
        val snap = evaluator.snapshot(SystemClock.elapsedRealtime())
        return when {
            !isShowing || snap.mode == OfferOverlayMode.HIDDEN -> "Oculto"
            snap.mode == OfferOverlayMode.SINGLE -> "1 oferta"
            multiCollapsed -> "Comparando ${snap.totalActive} (recolhido)"
            else -> "Comparando ${snap.totalActive} ofertas"
        }
    }

    fun hide() {
        handler.removeCallbacks(expireRunnable)
        handler.removeCallbacks(progressRunnable)
        evaluator.clear()
        removeWindowOnly()
        renderedMode = OfferOverlayMode.HIDDEN
        multiCollapsed = false
        currentSingleOfferId = null
    }

    private fun removeWindowOnly() {
        if (isShowing && overlayView != null) {
            try {
                windowManager?.removeViewImmediate(overlayView)
                debugLog("$lockLogPrefix overlay_hide_success")
            } catch (_: Exception) {
                debugLog("$lockLogPrefix overlay_hide_failure")
            }
        }
        isShowing = false
        overlayView = null
        cardView = null
        metricsRow = null
        currentLayoutParams = null
        metricValueViews.clear()
        metricBarViews.clear()
        metricLabelViews.clear()
        badgeTextView = null
        signalTextView = null
        summaryTextView = null
        multiCardView = null
        multiTitleView = null
        multiExtraView = null
        multiToggleView = null
        multiRowsContainer = null
        multiCollapsedSummaryView = null
        multiRowRefs.clear()
    }

    private fun refreshFromEvaluator() {
        val now = SystemClock.elapsedRealtime()
        val snap = evaluator.snapshot(now)
        if (snap.mode == OfferOverlayMode.HIDDEN) {
            removeWindowOnly()
            renderedMode = OfferOverlayMode.HIDDEN
            return
        }
        renderSnapshot(snap, now, animateEntry = false)
        scheduleNextExpiration(now)
    }

    private fun scheduleNextExpiration(now: Long) {
        handler.removeCallbacks(expireRunnable)
        val delay = evaluator.nextExpirationDelayMs(now) ?: return
        handler.postDelayed(expireRunnable, delay)
    }

    private fun renderSnapshot(
        snapshot: OfferComparisonSnapshot,
        now: Long,
        animateEntry: Boolean,
    ) {
        val wm = windowManager ?: return
        if (snapshot.mode == OfferOverlayMode.HIDDEN) {
            removeWindowOnly()
            renderedMode = OfferOverlayMode.HIDDEN
            return
        }

        val signature = buildLayoutSignature(snapshot.mode)
        val shouldRebuild = !isShowing ||
            overlayView == null ||
            currentLayoutParams == null ||
            renderedMode != snapshot.mode ||
            layoutSignature != signature

        if (shouldRebuild) {
            layoutSignature = signature
            renderedMode = snapshot.mode
            if (snapshot.mode == OfferOverlayMode.SINGLE) {
                buildSingleOverlay(wm)
            } else {
                buildMultiOverlay(wm)
            }
            if (animateEntry) {
                animateFadeIn(overlayView)
            }
        }

        if (snapshot.mode == OfferOverlayMode.SINGLE) {
            handler.removeCallbacks(progressRunnable)
            bindSingleData(snapshot.visible.first())
        } else {
            bindMultiData(snapshot, now)
            handler.removeCallbacks(progressRunnable)
            if (!multiCollapsed) {
                handler.postDelayed(progressRunnable, 500L)
            }
        }
    }

    private fun animateFadeIn(view: View?) {
        if (view == null) return
        val scale = runCatching {
            Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE)
        }.getOrDefault(1f)
        if (scale == 0f) return
        view.alpha = 0f
        view.animate()
            .alpha(1f)
            .setDuration((140L * scale).toLong().coerceIn(60L, 220L))
            .start()
    }

    private fun buildSingleOverlay(wm: WindowManager) {
        removeWindowOnly()
        val screenWidth = context.resources.displayMetrics.widthPixels
        val screenHeight = context.resources.displayMetrics.heightPixels
        val sidePosition = SettingsManager.position == 1 || SettingsManager.position == 2
        val horizontalMargin = if (sidePosition) 0 else dpToPx(16f)
        val cardWidth =
            (screenWidth - (horizontalMargin * 2))
                .coerceAtMost(if (sidePosition) dpToPx(104f) else dpToPx(356f))

        val container = FrameLayout(context)
        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(
                dpToPx(if (sidePosition) 12f else 18f),
                dpToPx(if (sidePosition) 12f else 16f),
                dpToPx(if (sidePosition) 12f else 18f),
                dpToPx(if (sidePosition) 12f else 16f),
            )
            layoutParams = FrameLayout.LayoutParams(cardWidth, FrameLayout.LayoutParams.WRAP_CONTENT)
        }

        val row = LinearLayout(context).apply {
            orientation = if (sidePosition) LinearLayout.VERTICAL else LinearLayout.HORIZONTAL
            gravity = if (sidePosition) Gravity.START else Gravity.CENTER_VERTICAL
            if (!sidePosition) {
                weightSum = enabledIndicators().size.toFloat().coerceAtLeast(1f)
            }
        }
        metricsRow = row

        val activeIndicators = enabledIndicators()
        activeIndicators.forEachIndexed { index, indicator ->
            val metricColumn = LinearLayout(context).apply {
                orientation = if (sidePosition) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
                gravity = if (sidePosition) Gravity.CENTER_VERTICAL else Gravity.START
                layoutParams = if (sidePosition) {
                    LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT,
                    ).apply {
                        bottomMargin = dpToPx(if (index < activeIndicators.lastIndex) 8f else 0f)
                    }
                } else {
                    LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                }
            }
            val valueRow = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
            }
            val accentBar = View(context).apply {
                layoutParams = LinearLayout.LayoutParams(dpToPx(4f), dpToPx(22f))
            }
            metricBarViews.add(accentBar)
            valueRow.addView(accentBar)

            val textColumn = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                    .apply { leftMargin = dpToPx(4f) }
            }
            val labelView = TextView(context).apply {
                text = indicator.overlayLabel
                typeface = Typeface.DEFAULT_BOLD
                includeFontPadding = false
                setSingleLine(true)
            }
            metricLabelViews.add(labelView)
            textColumn.addView(labelView)

            val valueView = TextView(context).apply {
                text = "--"
                typeface = Typeface.DEFAULT_BOLD
                includeFontPadding = false
                setSingleLine(true)
            }
            metricValueViews.add(valueView)
            textColumn.addView(valueView)
            valueRow.addView(textColumn)
            metricColumn.addView(valueRow)
            row.addView(metricColumn)
        }

        card.addView(row)
        card.addView(spacer(if (sidePosition) 8f else 11f))

        val footerRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        badgeTextView = TextView(context).apply {
            text = "APP"
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            setSingleLine(true)
            ellipsize = TextUtils.TruncateAt.END
            setPadding(dpToPx(6f), dpToPx(3f), dpToPx(6f), dpToPx(3f))
        }
        footerRow.addView(badgeTextView)

        summaryTextView = TextView(context).apply {
            text = if (sidePosition) "0h00m\n0.0km" else "0h00m · 0.0km"
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            setSingleLine(!sidePosition)
            maxLines = if (sidePosition) 2 else 1
            ellipsize = TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
            setPadding(dpToPx(5f), 0, 0, 0)
        }
        footerRow.addView(summaryTextView)

        if (!sidePosition) {
            signalTextView = TextView(context).apply {
                text = "bom"
                typeface = Typeface.DEFAULT_BOLD
                includeFontPadding = false
                setSingleLine(true)
                ellipsize = TextUtils.TruncateAt.END
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { leftMargin = dpToPx(8f) }
                setPadding(dpToPx(7f), dpToPx(4f), dpToPx(7f), dpToPx(4f))
            }
            footerRow.addView(signalTextView)
        }

        card.addView(footerRow)
        container.addView(card)
        overlayView = container
        cardView = card

        applySingleVisualStyle(signalColor = resolveSignalColor(EvaluatedSignal.GOOD))
        card.setOnClickListener {
            val id = currentSingleOfferId
            if (id != null) removeOffer(id) else hide()
        }
        attachDragBehavior(card)

        attachToWindow(wm, container, screenWidth, screenHeight, horizontalMargin)
    }

    private fun buildMultiOverlay(wm: WindowManager) {
        removeWindowOnly()
        val screenWidth = context.resources.displayMetrics.widthPixels
        val screenHeight = context.resources.displayMetrics.heightPixels
        val horizontalMargin = dpToPx(12f)
        val cardWidth = (screenWidth - (horizontalMargin * 2)).coerceAtMost(dpToPx(340f))
        val palette = resolveMultiPalette()

        val container = FrameLayout(context)
        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(14f), dpToPx(12f), dpToPx(14f), dpToPx(12f))
            background = GradientDrawable().apply {
                setColor(palette.backgroundColor)
                cornerRadius = dpToPx(20f).toFloat()
                setStroke(dpToPx(1f), palette.borderColor)
            }
            alpha = (SettingsManager.opacity / 100f).coerceIn(0.45f, 1f)
            layoutParams = FrameLayout.LayoutParams(cardWidth, FrameLayout.LayoutParams.WRAP_CONTENT)
        }

        val header = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val title = TextView(context).apply {
            text = "2 OFERTAS"
            setTextColor(palette.primaryTextColor)
            textSize = 12f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            letterSpacing = 0.06f
            includeFontPadding = false
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        multiTitleView = title
        header.addView(title)

        val extraBadge = TextView(context).apply {
            visibility = View.GONE
            setTextColor(palette.mutedTextColor)
            textSize = 10f
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            setPadding(dpToPx(6f), dpToPx(3f), dpToPx(6f), dpToPx(3f))
            background = GradientDrawable().apply {
                setColor(palette.surfaceColor)
                cornerRadius = dpToPx(8f).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { rightMargin = dpToPx(6f) }
        }
        multiExtraView = extraBadge
        header.addView(extraBadge)

        val toggleBtn = TextView(context).apply {
            text = "Recolher"
            setTextColor(palette.mutedTextColor)
            textSize = 11f
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            setPadding(dpToPx(8f), dpToPx(4f), dpToPx(8f), dpToPx(4f))
            background = GradientDrawable().apply {
                setColor(palette.surfaceColor)
                cornerRadius = dpToPx(8f).toFloat()
            }
            setOnClickListener {
                multiCollapsed = !multiCollapsed
                refreshFromEvaluator()
            }
        }
        multiToggleView = toggleBtn
        header.addView(toggleBtn)

        val closeBtn = TextView(context).apply {
            text = "✕"
            setTextColor(palette.mutedTextColor)
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            setPadding(dpToPx(9f), dpToPx(4f), dpToPx(4f), dpToPx(4f))
            setOnClickListener { hide() }
        }
        header.addView(closeBtn)
        card.addView(header)

        val collapsedSummary = TextView(context).apply {
            visibility = View.GONE
            setTextColor(palette.primaryTextColor)
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            includeFontPadding = false
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            setPadding(0, dpToPx(6f), 0, 0)
            setOnClickListener {
                multiCollapsed = false
                refreshFromEvaluator()
            }
        }
        multiCollapsedSummaryView = collapsedSummary
        card.addView(collapsedSummary)

        val rowsContainer = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dpToPx(8f) }
        }
        multiRowsContainer = rowsContainer

        repeat(3) { index ->
            val rowViews = createMultiOfferRow(palette, topMarginDp = if (index == 0) 0f else 8f)
            multiRowRefs.add(rowViews)
            rowsContainer.addView(rowViews.root)
        }
        card.addView(rowsContainer)

        container.addView(card)
        overlayView = container
        multiCardView = card
        attachDragBehavior(card)

        attachToWindow(wm, container, screenWidth, screenHeight, horizontalMargin)
    }

    private fun createMultiOfferRow(palette: MultiPalette, topMarginDp: Float): MultiOfferRowViews {
        val root = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(10f), dpToPx(8f), dpToPx(10f), dpToPx(7f))
            background = GradientDrawable().apply {
                setColor(palette.surfaceColor)
                cornerRadius = dpToPx(14f).toFloat()
                setStroke(dpToPx(1f), palette.borderColor)
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dpToPx(topMarginDp) }
        }

        val mainRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val bar = View(context).apply {
            layoutParams = LinearLayout.LayoutParams(dpToPx(4f), dpToPx(38f)).apply {
                rightMargin = dpToPx(8f)
            }
        }
        mainRow.addView(bar)

        val iconBox = FrameLayout(context).apply {
            layoutParams = LinearLayout.LayoutParams(dpToPx(28f), dpToPx(28f)).apply {
                rightMargin = dpToPx(8f)
            }
        }
        val icon = ImageView(context).apply {
            scaleType = ImageView.ScaleType.FIT_CENTER
            layoutParams = FrameLayout.LayoutParams(dpToPx(28f), dpToPx(28f))
        }
        val iconFallback = TextView(context).apply {
            gravity = Gravity.CENTER
            textSize = 10f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.WHITE)
            layoutParams = FrameLayout.LayoutParams(dpToPx(28f), dpToPx(28f))
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(8f).toFloat()
                setColor(Color.rgb(45, 58, 76))
            }
        }
        iconBox.addView(iconFallback)
        iconBox.addView(icon)
        mainRow.addView(iconBox)

        val center = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }

        val topLine = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val platformText = TextView(context).apply {
            textSize = 12f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(palette.primaryTextColor)
            includeFontPadding = false
            setSingleLine(true)
            ellipsize = TextUtils.TruncateAt.END
        }
        topLine.addView(platformText)

        val bestBadge = TextView(context).apply {
            text = "MELHOR"
            visibility = View.GONE
            textSize = 9f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.rgb(16, 21, 30))
            includeFontPadding = false
            setPadding(dpToPx(5f), dpToPx(2f), dpToPx(5f), dpToPx(2f))
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(6f).toFloat()
                setColor(Color.rgb(83, 234, 176))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { leftMargin = dpToPx(6f) }
        }
        topLine.addView(bestBadge)

        val simBadge = TextView(context).apply {
            text = "TESTE"
            visibility = View.GONE
            textSize = 9f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.rgb(255, 198, 98))
            includeFontPadding = false
            setPadding(dpToPx(5f), dpToPx(2f), dpToPx(5f), dpToPx(2f))
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(6f).toFloat()
                setColor(Color.argb(40, 255, 198, 98))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { leftMargin = dpToPx(5f) }
        }
        topLine.addView(simBadge)

        val spacer = View(context).apply {
            layoutParams = LinearLayout.LayoutParams(0, 1, 1f)
        }
        topLine.addView(spacer)

        val valueText = TextView(context).apply {
            textSize = (SettingsManager.fontSize * 0.9f).coerceIn(14f, 17f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(palette.primaryTextColor)
            includeFontPadding = false
            setSingleLine(true)
        }
        topLine.addView(valueText)
        center.addView(topLine)

        val metricsLine = TextView(context).apply {
            textSize = (SettingsManager.fontSize * 0.78f).coerceIn(11f, 13f)
            setTextColor(palette.primaryTextColor)
            includeFontPadding = false
            setSingleLine(true)
            ellipsize = TextUtils.TruncateAt.END
            setPadding(0, dpToPx(2f), 0, 0)
        }
        center.addView(metricsLine)

        val routeLine = TextView(context).apply {
            textSize = 11f
            setTextColor(palette.mutedTextColor)
            includeFontPadding = false
            setSingleLine(true)
            ellipsize = TextUtils.TruncateAt.END
            setPadding(0, dpToPx(1f), 0, 0)
        }
        center.addView(routeLine)

        mainRow.addView(center)
        root.addView(mainRow)

        val timerTrack = FrameLayout(context).apply {
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(2f).toFloat()
                setColor(Color.argb(45, 255, 255, 255))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dpToPx(3f),
            ).apply { topMargin = dpToPx(5f) }
        }
        val timerFill = View(context).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
        }
        timerTrack.addView(timerFill)
        root.addView(timerTrack)

        return MultiOfferRowViews(
            root = root,
            bar = bar,
            icon = icon,
            iconFallback = iconFallback,
            platformText = platformText,
            bestBadge = bestBadge,
            simBadge = simBadge,
            valueText = valueText,
            metricsLine = metricsLine,
            routeLine = routeLine,
            timerFill = timerFill,
            timerTrack = timerTrack,
        )
    }

    private fun bindSingleData(offer: EvaluatedOffer) {
        currentSingleOfferId = offer.localOfferId
        val signalColor = resolveSignalColor(offer.signal)
        applySingleVisualStyle(signalColor)

        val indicatorValues = enabledIndicators().map { indicator ->
            when (indicator) {
                OverlayIndicator.GAIN_PER_KM -> formatMetricValue(offer.gainPerKm)
                OverlayIndicator.GAIN_PER_HOUR -> formatMetricValue(offer.gainPerHour)
                OverlayIndicator.PROFIT_PER_HOUR -> formatMetricValue(offer.profitValue)
                OverlayIndicator.RATING -> String.format(brLocale, "%.1f", offer.rating ?: 5.0)
            }
        }
        metricValueViews.forEachIndexed { index, textView ->
            textView.text = indicatorValues.getOrElse(index) { "--" }
        }

        val label = if (offer.source.isSimulation) {
            "${offer.platform.uppercase()} · TESTE"
        } else {
            offer.platform.uppercase()
        }
        badgeTextView?.text = label
        signalTextView?.text = offer.signal.label
        val sidePosition = SettingsManager.position == 1 || SettingsManager.position == 2
        summaryTextView?.text = if (sidePosition) {
            "${formatDuration(offer.totalMinutes)}\n${String.format(brLocale, "%.1f", offer.totalKm)}km"
        } else {
            "${formatDuration(offer.totalMinutes)} · ${String.format(brLocale, "%.1f", offer.totalKm)}km"
        }

        overlayView?.let { view ->
            currentLayoutParams?.let { params ->
                runCatching { windowManager?.updateViewLayout(view, params) }
            }
        }
    }

    private fun bindMultiData(snapshot: OfferComparisonSnapshot, now: Long) {
        val palette = resolveMultiPalette()
        multiTitleView?.text = "${snapshot.totalActive} OFERTAS"
        multiExtraView?.apply {
            visibility = if (snapshot.extraCount > 0) View.VISIBLE else View.GONE
            text = "+${snapshot.extraCount}"
        }
        multiToggleView?.text = if (multiCollapsed) "Expandir" else "Recolher"

        if (multiCollapsed) {
            multiRowsContainer?.visibility = View.GONE
            val top = snapshot.visible.firstOrNull()
            multiCollapsedSummaryView?.apply {
                visibility = View.VISIBLE
                text = if (top != null) {
                    "${top.platform.uppercase()} ${top.grossValueText} · ${formatCurrency(top.gainPerKm)}/km"
                } else {
                    "Toque para comparar"
                }
            }
        } else {
            multiCollapsedSummaryView?.visibility = View.GONE
            multiRowsContainer?.visibility = View.VISIBLE
            multiRowRefs.forEachIndexed { index, row ->
                val offer = snapshot.visible.getOrNull(index)
                if (offer == null) {
                    row.root.visibility = View.GONE
                    return@forEachIndexed
                }
                row.root.visibility = View.VISIBLE
                val isBest = offer.localOfferId == snapshot.bestOfferId
                val signalColor = resolveSignalColor(offer.signal)

                row.root.background = GradientDrawable().apply {
                    setColor(if (isBest) palette.bestSurfaceColor else palette.surfaceColor)
                    cornerRadius = dpToPx(14f).toFloat()
                    setStroke(dpToPx(if (isBest) 2f else 1f), if (isBest) signalColor else palette.borderColor)
                }
                row.bar.background = GradientDrawable().apply {
                    cornerRadius = dpToPx(3f).toFloat()
                    setColor(signalColor)
                }

                val appIcon = resolvePlatformIcon(offer.platform)
                if (appIcon != null) {
                    row.icon.setImageDrawable(appIcon)
                    row.icon.visibility = View.VISIBLE
                    row.iconFallback.visibility = View.GONE
                } else {
                    row.icon.visibility = View.GONE
                    row.iconFallback.visibility = View.VISIBLE
                    row.iconFallback.text = platformShortBadge(offer.platform)
                    row.iconFallback.background = GradientDrawable().apply {
                        cornerRadius = dpToPx(8f).toFloat()
                        setColor(platformColor(offer.platform))
                    }
                }

                row.platformText.text = offer.platform.uppercase()
                row.bestBadge.visibility = if (isBest) View.VISIBLE else View.GONE
                row.simBadge.visibility = if (offer.source.isSimulation) View.VISIBLE else View.GONE
                row.valueText.text = offer.grossValueText

                val parts = mutableListOf<String>()
                if (SettingsManager.indicators["R$/Km"] == true) {
                    parts.add(if (offer.totalKm > 0) "${formatCurrency(offer.gainPerKm)}/km" else "--/km")
                }
                if (SettingsManager.indicators["R$/Hora"] == true) {
                    parts.add(if (offer.totalMinutes > 0) "${formatCurrency(offer.gainPerHour)}/h" else "--/h")
                }
                if (SettingsManager.indicators["Lucro/H"] == true && parts.size < 2) {
                    parts.add(if (offer.totalKm > 0) "Lucro ${formatCurrency(offer.profitValue)}" else "--")
                }
                if (SettingsManager.indicators["Nota"] == true && offer.rating != null && parts.size < 3) {
                    parts.add(String.format(brLocale, "★ %.2f", offer.rating))
                }
                row.metricsLine.text = if (parts.isEmpty()) {
                    "${formatCurrency(offer.gainPerKm)}/km  •  ${formatCurrency(offer.gainPerHour)}/h"
                } else {
                    parts.joinToString("  •  ")
                }
                row.routeLine.text = "${String.format(brLocale, "%.1f", offer.totalKm)} km  •  ${offer.totalMinutes} min"
                row.root.setOnClickListener { removeOffer(offer.localOfferId) }
            }
            updateProgressBars(snapshot, now)
        }

        overlayView?.let { view ->
            currentLayoutParams?.let { params ->
                runCatching { windowManager?.updateViewLayout(view, params) }
            }
        }
    }

    private fun updateProgressBars(snapshot: OfferComparisonSnapshot, now: Long) {
        val totalDuration = (SettingsManager.duration.coerceAtLeast(3) * 1000L).toFloat()
        multiRowRefs.forEachIndexed { index, row ->
            val offer = snapshot.visible.getOrNull(index) ?: return@forEachIndexed
            val remaining = (offer.expiresAtElapsedMs - now).coerceAtLeast(0L).toFloat()
            val fraction = (remaining / totalDuration).coerceIn(0f, 1f)
            val signalColor = resolveSignalColor(offer.signal)
            row.timerFill.background = GradientDrawable().apply {
                cornerRadius = dpToPx(2f).toFloat()
                setColor(signalColor)
            }
            row.timerFill.pivotX = 0f
            row.timerFill.scaleX = fraction
        }
    }

    private fun attachToWindow(
        wm: WindowManager,
        container: View,
        screenWidth: Int,
        screenHeight: Int,
        horizontalMargin: Int,
    ) {
        container.measure(
            View.MeasureSpec.makeMeasureSpec(screenWidth, View.MeasureSpec.AT_MOST),
            View.MeasureSpec.makeMeasureSpec(screenHeight, View.MeasureSpec.AT_MOST),
        )
        val initialPosition = resolveInitialPosition(
            screenWidth = screenWidth,
            screenHeight = screenHeight,
            overlayWidth = container.measuredWidth,
            overlayHeight = container.measuredHeight,
            margin = horizontalMargin,
        )
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = initialPosition.first
            y = initialPosition.second
        }
        currentLayoutParams = params
        runCatching {
            wm.addView(container, params)
            isShowing = true
            debugLog("$lockLogPrefix overlay_add_view_success mode=$renderedMode")
        }.onFailure { error ->
            debugLog("$lockLogPrefix overlay_add_view_failure ${error.message}")
        }
    }

    private fun applySingleVisualStyle(signalColor: Int) {
        val theme = resolveThemePalette()
        val sidePosition = SettingsManager.position == 1 || SettingsManager.position == 2
        val labelSize = if (sidePosition) 9f else (SettingsManager.fontSize * 0.42f).coerceIn(9f, 11f)
        val valueSize = if (sidePosition) 18f else (SettingsManager.fontSize * 0.9f).coerceIn(18f, 22f)
        val footerSize = if (sidePosition) 10f else (SettingsManager.fontSize * 0.55f).coerceIn(11f, 13f)

        cardView?.background = GradientDrawable().apply {
            setColor(theme.backgroundColor)
            if (sidePosition) {
                val radius = dpToPx(18f).toFloat()
                cornerRadii = if (SettingsManager.position == 1) {
                    floatArrayOf(0f, 0f, radius, radius, radius, radius, 0f, 0f)
                } else {
                    floatArrayOf(radius, radius, 0f, 0f, 0f, 0f, radius, radius)
                }
            } else {
                cornerRadius = dpToPx(20f).toFloat()
            }
            setStroke(dpToPx(if (sidePosition) 5f else 6f), signalColor)
        }
        cardView?.alpha = SettingsManager.opacity / 100f
        metricLabelViews.forEach { it.setTextColor(theme.labelColor); it.textSize = labelSize }
        metricValueViews.forEach { it.setTextColor(theme.primaryTextColor); it.textSize = valueSize }
        metricBarViews.forEach { bar ->
            bar.background = GradientDrawable().apply {
                cornerRadius = dpToPx(5f).toFloat()
                setColor(signalColor)
            }
        }
        badgeTextView?.apply {
            setTextColor(theme.badgeTextColor)
            textSize = if (sidePosition) 10f else (SettingsManager.fontSize * 0.45f).coerceIn(9f, 10f)
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(5f).toFloat()
                setColor(theme.badgeBackgroundColor)
            }
        }
        signalTextView?.apply {
            setTextColor(Color.WHITE)
            textSize = 10f
            background = GradientDrawable().apply {
                cornerRadius = dpToPx(5f).toFloat()
                setColor(signalColor)
            }
        }
        summaryTextView?.apply {
            setTextColor(theme.primaryTextColor)
            textSize = footerSize
        }
    }

    private fun resolvePlatformIcon(platform: String): Drawable? {
        if (appIconCache.containsKey(platform)) return appIconCache[platform]
        val candidates = when (OfferIdentity.canonicalPlatform(platform)) {
            "Uber" -> listOf("com.ubercab.driver")
            "99" -> listOf("com.app99.driver", "com.taxis99.driver", "com.nineninetaxis.driver", "com.taxis99")
            "MoveSj" -> listOf("br.com.devbase.movesj.prestador")
            "MeLevaSJ" -> listOf("br.com.melevasj.taxi.drivermachine")
            else -> emptyList()
        }
        val icon = candidates.firstNotNullOfOrNull { pkg ->
            try {
                context.packageManager.getApplicationIcon(pkg)
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }
        appIconCache[platform] = icon
        return icon
    }

    private fun platformShortBadge(platform: String): String = when (OfferIdentity.canonicalPlatform(platform)) {
        "Uber" -> "U"
        "99" -> "99"
        "MoveSj" -> "MV"
        "MeLevaSJ" -> "ML"
        else -> platform.take(2).uppercase()
    }

    private fun platformColor(platform: String): Int = when (OfferIdentity.canonicalPlatform(platform)) {
        "Uber" -> Color.rgb(28, 32, 40)
        "99" -> Color.rgb(214, 152, 0)
        "MoveSj" -> Color.rgb(29, 114, 184)
        "MeLevaSJ" -> Color.rgb(34, 139, 98)
        else -> Color.rgb(66, 78, 96)
    }

    private fun enabledIndicators(): List<OverlayIndicator> {
        val indicators = mutableListOf<OverlayIndicator>()
        if (SettingsManager.indicators["R$/Km"] == true) indicators.add(OverlayIndicator.GAIN_PER_KM)
        if (SettingsManager.indicators["R$/Hora"] == true) indicators.add(OverlayIndicator.GAIN_PER_HOUR)
        if (SettingsManager.indicators["Lucro/H"] == true) indicators.add(OverlayIndicator.PROFIT_PER_HOUR)
        if (SettingsManager.indicators["Nota"] == true) indicators.add(OverlayIndicator.RATING)
        return indicators.ifEmpty {
            listOf(
                OverlayIndicator.GAIN_PER_KM,
                OverlayIndicator.GAIN_PER_HOUR,
                OverlayIndicator.PROFIT_PER_HOUR,
            )
        }
    }

    private fun resolveSignalColor(status: EvaluatedSignal): Int {
        if (SettingsManager.colorBlind) {
            return when (status) {
                EvaluatedSignal.GOOD -> Color.parseColor("#1F78FF")
                EvaluatedSignal.MEDIUM -> Color.parseColor("#F39C12")
                EvaluatedSignal.BAD -> Color.parseColor("#7E57C2")
            }
        }
        return when (status) {
            EvaluatedSignal.GOOD -> Color.parseColor("#18B663")
            EvaluatedSignal.MEDIUM -> Color.parseColor("#F39C12")
            EvaluatedSignal.BAD -> Color.parseColor("#E74C3C")
        }
    }

    private fun resolveThemePalette(): OverlayThemePalette = when (SettingsManager.theme) {
        0 -> OverlayThemePalette(
            backgroundColor = Color.parseColor("#FFFFFF"),
            primaryTextColor = Color.parseColor("#161616"),
            labelColor = Color.parseColor("#7A7A7A"),
            badgeBackgroundColor = Color.parseColor("#111111"),
            badgeTextColor = Color.WHITE,
        )
        2 -> OverlayThemePalette(
            backgroundColor = Color.parseColor("#A7EFC0"),
            primaryTextColor = Color.BLACK,
            labelColor = Color.BLACK,
            badgeBackgroundColor = Color.BLACK,
            badgeTextColor = Color.WHITE,
        )
        else -> OverlayThemePalette(
            backgroundColor = Color.parseColor("#131313"),
            primaryTextColor = Color.parseColor("#F7F7F7"),
            labelColor = Color.parseColor("#A6A6A6"),
            badgeBackgroundColor = Color.parseColor("#F2F2F2"),
            badgeTextColor = Color.parseColor("#111111"),
        )
    }

    private fun resolveMultiPalette(): MultiPalette = when (SettingsManager.theme) {
        0 -> MultiPalette(
            backgroundColor = Color.rgb(248, 250, 252),
            surfaceColor = Color.rgb(235, 240, 246),
            bestSurfaceColor = Color.rgb(220, 247, 236),
            borderColor = Color.rgb(203, 213, 225),
            primaryTextColor = Color.rgb(16, 21, 30),
            mutedTextColor = Color.rgb(90, 102, 120),
        )
        2 -> MultiPalette(
            backgroundColor = Color.rgb(167, 239, 192),
            surfaceColor = Color.rgb(142, 222, 170),
            bestSurfaceColor = Color.rgb(122, 214, 155),
            borderColor = Color.rgb(70, 148, 100),
            primaryTextColor = Color.BLACK,
            mutedTextColor = Color.rgb(30, 62, 42),
        )
        else -> MultiPalette(
            backgroundColor = Color.rgb(16, 21, 30),
            surfaceColor = Color.rgb(30, 38, 51),
            bestSurfaceColor = Color.rgb(20, 48, 43),
            borderColor = Color.rgb(53, 65, 82),
            primaryTextColor = Color.WHITE,
            mutedTextColor = Color.rgb(166, 180, 199),
        )
    }

    private fun buildLayoutSignature(mode: OfferOverlayMode): String = listOf(
        mode.name,
        SettingsManager.position,
        SettingsManager.theme,
        SettingsManager.fontSize,
        SettingsManager.opacity,
        SettingsManager.duration,
        SettingsManager.colorBlind,
        SettingsManager.indicators["R$/Km"] == true,
        SettingsManager.indicators["R$/Hora"] == true,
        SettingsManager.indicators["Lucro/H"] == true,
        SettingsManager.indicators["Nota"] == true,
    ).joinToString("|")

    private fun attachDragBehavior(view: View) {
        var startX = 0
        var startY = 0
        var touchStartX = 0f
        var touchStartY = 0f
        var hasMoved = false

        view.setOnTouchListener { touchedView, event ->
            val params = currentLayoutParams ?: return@setOnTouchListener false
            val overlay = overlayView ?: return@setOnTouchListener false
            val maxX = max(0, context.resources.displayMetrics.widthPixels - overlay.width)
            val maxY = max(0, context.resources.displayMetrics.heightPixels - overlay.height)

            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    touchStartX = event.rawX
                    touchStartY = event.rawY
                    hasMoved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val deltaX = (event.rawX - touchStartX).toInt()
                    val deltaY = (event.rawY - touchStartY).toInt()
                    hasMoved = hasMoved || kotlin.math.abs(deltaX) > dpToPx(4f) || kotlin.math.abs(deltaY) > dpToPx(4f)
                    params.x = (startX + deltaX).coerceIn(0, maxX)
                    params.y = (startY + deltaY).coerceIn(0, maxY)
                    runCatching { windowManager?.updateViewLayout(overlay, params) }
                    true
                }
                MotionEvent.ACTION_UP,
                MotionEvent.ACTION_CANCEL -> {
                    if (hasMoved) {
                        SettingsManager.updateOverlayOffset(context, params.x, params.y)
                    } else {
                        touchedView.performClick()
                    }
                    true
                }
                else -> false
            }
        }
    }

    private fun resolveInitialPosition(
        screenWidth: Int,
        screenHeight: Int,
        overlayWidth: Int,
        overlayHeight: Int,
        margin: Int,
    ): Pair<Int, Int> {
        if (SettingsManager.hasCustomPosition) {
            val customX = SettingsManager.overlayOffsetX.coerceIn(0, max(0, screenWidth - overlayWidth))
            val customY = SettingsManager.overlayOffsetY.coerceIn(0, max(0, screenHeight - overlayHeight))
            return customX to customY
        }
        val edgeMargin = if (SettingsManager.position == 1 || SettingsManager.position == 2) 0 else margin
        val topY = dpToPx(40f)
        val centeredX = ((screenWidth - overlayWidth) / 2).coerceAtLeast(0)
        val centeredY = ((screenHeight - overlayHeight) / 2).coerceAtLeast(0)
        val rightX = (screenWidth - overlayWidth - edgeMargin).coerceAtLeast(0)
        val bottomY = (screenHeight - overlayHeight - dpToPx(40f)).coerceAtLeast(0)

        return when (SettingsManager.position) {
            1 -> edgeMargin to centeredY
            2 -> rightX to centeredY
            3 -> centeredX to bottomY
            else -> centeredX to topY
        }
    }

    private fun formatMetricValue(value: Double): String = String.format(brLocale, "%.2f", value)
    private fun formatCurrency(value: Double): String = "R$ ${String.format(brLocale, "%.2f", value)}"
    private fun formatDuration(totalMinutes: Int): String {
        val hours = totalMinutes / 60
        val minutes = totalMinutes % 60
        return "${hours}h${minutes.toString().padStart(2, '0')}m"
    }

    private fun spacer(heightDp: Float): View = View(context).apply {
        layoutParams = LinearLayout.LayoutParams(1, dpToPx(heightDp))
    }

    private fun dpToPx(dp: Float): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        dp,
        context.resources.displayMetrics,
    ).toInt()

    private fun debugLog(message: String) {
        if ((context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            Log.d(logTag, message)
        }
    }

    private data class OverlayThemePalette(
        val backgroundColor: Int,
        val primaryTextColor: Int,
        val labelColor: Int,
        val badgeBackgroundColor: Int,
        val badgeTextColor: Int,
    )

    private data class MultiPalette(
        val backgroundColor: Int,
        val surfaceColor: Int,
        val bestSurfaceColor: Int,
        val borderColor: Int,
        val primaryTextColor: Int,
        val mutedTextColor: Int,
    )

    private enum class OverlayIndicator(val overlayLabel: String) {
        GAIN_PER_KM("R$/Km"),
        GAIN_PER_HOUR("R$/Hora"),
        PROFIT_PER_HOUR("Lucro"),
        RATING("Nota"),
    }
}
