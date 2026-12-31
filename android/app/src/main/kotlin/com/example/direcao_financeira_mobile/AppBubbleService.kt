package com.example.direcao_financeira_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.PixelFormat
import android.graphics.Rect
import android.content.res.ColorStateList
import android.graphics.drawable.RippleDrawable
import android.widget.ScrollView
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import kotlin.math.abs

class AppBubbleService : Service() {
    private val bubbleAssetPath = "flutter_assets/assets/images/simbolo_direcao_financeira.png"
    private val trafficLightActiveAccentColor = OverlayColors.negative
    private val trafficLightInactiveAccentColor = OverlayColors.positive

    private var windowManager: WindowManager? = null
    private var bubbleView: View? = null
    private var menuView: View? = null
    private var removeTargetView: TextView? = null
    private var trafficLightActionView: TextView? = null
    private var trafficLightIconView: ImageView? = null
    private var recordingActionView: TextView? = null
    private var recordingIconView: ImageView? = null
    private var bubbleLayoutParams: WindowManager.LayoutParams? = null
    private var menuLayoutParams: WindowManager.LayoutParams? = null
    private var removeTargetLayoutParams: WindowManager.LayoutParams? = null
    private var isBubbleOverRemoveTarget = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                setBubbleEnabled(this, false)
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START, null -> {
                if (!Settings.canDrawOverlays(this)) {
                    setBubbleEnabled(this, false)
                    stopSelf()
                    return START_NOT_STICKY
                }

                setBubbleEnabled(this, true)
                startForeground(NOTIFICATION_ID, createNotification())
                ensureBubbleVisible()
                isRunning = true
                return START_STICKY
            }
            else -> return START_NOT_STICKY
        }
    }

    override fun onDestroy() {
        removeRemoveTarget()
        removeMenu()
        removeBubble()
        stopForeground(STOP_FOREGROUND_REMOVE)
        isRunning = false
        super.onDestroy()
    }

    private fun ensureBubbleVisible() {
        if (bubbleView != null) {
            return
        }

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val bubbleSize = 56.dp

        val iconView =
            ImageView(this).apply {
                runCatching {
                    assets.open(bubbleAssetPath).use { stream ->
                        val bitmap = BitmapFactory.decodeStream(stream)
                        setImageBitmap(bitmap)
                    }
                }.onFailure {
                    setImageResource(R.mipmap.ic_launcher)
                }
                scaleType = ImageView.ScaleType.FIT_CENTER
                contentDescription = "Atalhos do Direção Financeira"
                setPadding(5.dp, 5.dp, 5.dp, 5.dp)
                layoutParams = WindowManager.LayoutParams(bubbleSize, bubbleSize)
            }

        val params =
            WindowManager.LayoutParams(
                bubbleSize,
                bubbleSize,
                resolveOverlayType(),
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                x = 0
                y = 160.dp
            }

        iconView.setOnTouchListener(
            object : View.OnTouchListener {
                private var initialX = 0
                private var initialY = 0
                private var initialTouchX = 0f
                private var initialTouchY = 0f
                private var wasDragged = false

                override fun onTouch(view: View, event: MotionEvent): Boolean {
                    val layoutParams = bubbleLayoutParams ?: return false

                    when (event.action) {
                        MotionEvent.ACTION_DOWN -> {
                            initialX = layoutParams.x
                            initialY = layoutParams.y
                            initialTouchX = event.rawX
                            initialTouchY = event.rawY
                            wasDragged = false
                            isBubbleOverRemoveTarget = false
                            return true
                        }

                        MotionEvent.ACTION_MOVE -> {
                            val nextX = initialX + (event.rawX - initialTouchX).toInt()
                            val nextY = initialY + (event.rawY - initialTouchY).toInt()
                            if (abs(nextX - initialX) > 6 || abs(nextY - initialY) > 6) {
                                wasDragged = true
                                removeMenu()
                                showRemoveTarget()
                            }
                            layoutParams.x = nextX
                            layoutParams.y = nextY
                            windowManager?.updateViewLayout(view, layoutParams)
                            bubbleBounds = rectOnScreen(view)
                                ?: Rect(layoutParams.x, layoutParams.y, layoutParams.x + bubbleSize, layoutParams.y + bubbleSize)
                            updateRemoveTargetState(event.rawX, event.rawY)
                            return true
                        }

                        MotionEvent.ACTION_UP -> {
                            val shouldRemove =
                                wasDragged && isTouchInsideRemoveTarget(event.rawX, event.rawY)
                            removeRemoveTarget()
                            if (shouldRemove) {
                                disableBubbleFromRemoveTarget()
                            } else if (!wasDragged) {
                                toggleMenu()
                            } else {
                                updateMenuPosition()
                            }
                            return true
                        }

                        MotionEvent.ACTION_CANCEL -> {
                            removeRemoveTarget()
                            return true
                        }
                    }

                    return false
                }
            },
        )

        iconView.addOnLayoutChangeListener { v, _, _, _, _, _, _, _, _ ->
            bubbleBounds = rectOnScreen(v)
        }
        bubbleView = iconView
        bubbleLayoutParams = params
        windowManager?.addView(iconView, params)
        iconView.post { if (bubbleView === iconView) bubbleBounds = rectOnScreen(iconView) }
    }

    private fun showRemoveTarget() {
        if (removeTargetView != null) {
            return
        }

        val targetWidth = 176.dp
        val targetHeight = 56.dp
        val screenWidth = resources.displayMetrics.widthPixels
        val screenHeight = resources.displayMetrics.heightPixels

        val targetView =
            TextView(this).apply {
                text = "Remover"
                gravity = Gravity.CENTER
                textSize = 15f
                typeface = OverlayTheme.bold(context)
                setTextColor(OverlayColors.white)
                background = createRemoveTargetBackground(isActive = false)
                alpha = 0f
                translationY = 12.dp.toFloat()
                elevation = 24.dp.toFloat()
            }

        val params =
            WindowManager.LayoutParams(
                targetWidth,
                targetHeight,
                resolveOverlayType(),
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                x = ((screenWidth - targetWidth) / 2).coerceAtLeast(0)
                y = (screenHeight - targetHeight - 72.dp).coerceAtLeast(0)
            }

        targetView.addOnLayoutChangeListener { v, _, _, _, _, _, _, _, _ ->
            if (removeTargetView === v) removeTargetBounds = rectOnScreen(v)
        }
        removeTargetView = targetView
        removeTargetLayoutParams = params
        windowManager?.addView(targetView, params)
        targetView.post { if (removeTargetView === targetView) removeTargetBounds = rectOnScreen(targetView) }
        targetView.animate().alpha(1f).translationY(0f).setDuration(140L).start()
    }

    private fun updateRemoveTargetState(rawX: Float, rawY: Float) {
        val targetView = removeTargetView ?: return
        val isActive = isTouchInsideRemoveTarget(rawX, rawY)
        if (isActive == isBubbleOverRemoveTarget) {
            return
        }

        isBubbleOverRemoveTarget = isActive
        targetView.background = createRemoveTargetBackground(isActive)
        targetView.animate()
            .scaleX(if (isActive) 1.08f else 1f)
            .scaleY(if (isActive) 1.08f else 1f)
            .setDuration(120L)
            .start()
    }

    private fun isTouchInsideRemoveTarget(rawX: Float, rawY: Float): Boolean {
        val params = removeTargetLayoutParams ?: return false
        val width = params.width.takeIf { it > 0 } ?: return false
        val height = params.height.takeIf { it > 0 } ?: return false

        return rawX >= params.x &&
            rawX <= params.x + width &&
            rawY >= params.y &&
            rawY <= params.y + height
    }

    private fun createRemoveTargetBackground(isActive: Boolean): GradientDrawable =
        OverlayTheme.shape(
            this,
            if (isActive) OverlayColors.danger else OverlayColors.background,
            28,
            if (isActive) OverlayColors.white else OverlayColors.edge,
        )

    private fun removeRemoveTarget() {
        removeTargetView?.let { view ->
            runCatching {
                windowManager?.removeView(view)
            }
        }
        removeTargetView = null
        removeTargetLayoutParams = null
        removeTargetBounds = null
        isBubbleOverRemoveTarget = false
    }

    private fun disableBubbleFromRemoveTarget() {
        setBubbleEnabled(this, false)
        stopSelf()
    }

    private fun toggleMenu() {
        if (menuView == null) {
            showMenu()
            return
        }

        removeMenu()
    }

    private fun showMenu() {
        if (menuView != null) {
            updateMenuPosition()
            return
        }

        val menuContainer =
            LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(8.dp, 8.dp, 8.dp, 8.dp)
            }

        val shiftsAction =
            createMenuActionRow(
                label = getString(R.string.app_bubble_action_shifts),
                iconRes = R.drawable.overlay_shifts,
                accentColor = OverlayColors.white,
                topMargin = 0,
                onClick = { dispatchBubbleAction(ACTION_OPEN_JOURNEY_SHIFTS) },
            )
        menuContainer.addView(shiftsAction.first)

        val ridesAction =
            createMenuActionRow(
                label = getString(R.string.app_bubble_action_rides),
                iconRes = R.drawable.overlay_rides,
                accentColor = OverlayColors.white,
                topMargin = 4.dp,
                onClick = { dispatchBubbleAction(ACTION_OPEN_JOURNEY_RIDES) },
            )
        menuContainer.addView(ridesAction.first)

        val recordingsAction =
            createMenuActionRow(
                label = getString(R.string.app_bubble_action_recordings),
                iconRes = R.drawable.overlay_recordings,
                accentColor = OverlayColors.white,
                topMargin = 4.dp,
                onClick = { dispatchBubbleAction(ACTION_OPEN_JOURNEY_RECORDINGS) },
            )
        menuContainer.addView(recordingsAction.first)

        val trafficLightAction =
            createMenuActionRow(
                label = resolveTrafficLightActionLabel(),
                iconRes = R.drawable.overlay_traffic,
                accentColor = resolveTrafficLightAccentColor(),
                topMargin = 4.dp,
                onClick = { dispatchBubbleAction(ACTION_TOGGLE_TRAFFIC_LIGHT) },
            )
        trafficLightActionView = trafficLightAction.second
        trafficLightIconView = trafficLightAction.third
        menuContainer.addView(trafficLightAction.first)

        val recordingAction =
            createMenuActionRow(
                label = resolveRecordingActionLabel(),
                iconRes = recordingIcon(),
                accentColor = resolveRecordingAccentColor(),
                topMargin = 4.dp,
                onClick = { dispatchBubbleAction(ACTION_TOGGLE_RECORDING) },
            )
        recordingActionView = recordingAction.second
        recordingIconView = recordingAction.third
        menuContainer.addView(recordingAction.first)

        val params =
            WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                resolveOverlayType(),
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
            }

        val panel = ScrollView(this).apply {
            background = OverlayTheme.shape(context, OverlayColors.background, 16, OverlayColors.edge)
            clipToOutline = true
            addView(menuContainer)
        }
        panel.addOnLayoutChangeListener { v, _, _, _, _, _, _, _, _ ->
            if (menuView === v) menuBounds = rectOnScreen(v)
        }
        menuView = panel
        menuLayoutParams = params
        windowManager?.addView(panel, params)
        updateMenuPosition()
        panel.post { if (menuView === panel) menuBounds = rectOnScreen(panel) }
        panel.alpha = 0f
        panel.translationY = 8.dp.toFloat()
        panel.animate().alpha(1f).translationY(0f).setDuration(140L).start()
    }

    private fun createMenuActionRow(
        label: String,
        iconRes: Int,
        accentColor: Int,
        topMargin: Int,
        dismissOnClick: Boolean = true,
        onClick: () -> Unit,
    ): Triple<View, TextView, ImageView> {
        val labelView =
            TextView(this).apply {
                text = label
                setTextColor(OverlayColors.white)
                textSize = 14f
                typeface = OverlayTheme.bold(context)
            }

        val iconView = ImageView(this).apply {
            setImageResource(iconRes)
            setColorFilter(accentColor)
            layoutParams = LinearLayout.LayoutParams(22.dp, 22.dp).apply {
                marginEnd = 12.dp
            }
        }

        val rowView =
            LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                minimumHeight = 48.dp
                background = RippleDrawable(
                    ColorStateList.valueOf(0x30FFFFFF),
                    OverlayTheme.shape(context, OverlayColors.surface, 12),
                    null,
                )
                setPadding(12.dp, 10.dp, 12.dp, 10.dp)
                addView(iconView)
                addView(labelView)
                setOnClickListener {
                    if (dismissOnClick) {
                        removeMenu()
                    }
                    onClick()
                }
            }

        rowView.layoutParams =
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                this.topMargin = topMargin
            }

        return Triple(rowView, labelView, iconView)
    }

    private fun resolveTrafficLightActionLabel(): String {
        return if (SettingsManager.trafficLightActive) {
            getString(R.string.app_bubble_action_disable_traffic_light)
        } else {
            getString(R.string.app_bubble_action_enable_traffic_light)
        }
    }

    private fun updateTrafficLightActionLabel() {
        trafficLightActionView?.text = resolveTrafficLightActionLabel()
    }

    private fun resolveTrafficLightAccentColor(): Int {
        return if (SettingsManager.trafficLightActive) {
            trafficLightActiveAccentColor
        } else {
            trafficLightInactiveAccentColor
        }
    }

    private fun updateTrafficLightIconAccent() {
        trafficLightIconView?.setColorFilter(resolveTrafficLightAccentColor())
    }

    private fun updateTrafficLightVisualState() {
        updateTrafficLightActionLabel()
        updateTrafficLightIconAccent()
    }

    private fun resolveRecordingActionLabel(): String {
        return if (RecordingForegroundService.isRecording()) {
            getString(R.string.app_bubble_action_disable_recording)
        } else {
            getString(R.string.app_bubble_action_enable_recording)
        }
    }

    private fun resolveRecordingAccentColor(): Int {
        return if (RecordingForegroundService.isRecording()) {
            OverlayColors.negative
        } else {
            OverlayColors.positive
        }
    }

    private fun updateRecordingVisualState() {
        recordingActionView?.text = resolveRecordingActionLabel()
        recordingIconView?.setImageResource(recordingIcon())
        recordingIconView?.setColorFilter(resolveRecordingAccentColor())
    }

    private fun recordingIcon() =
        if (RecordingForegroundService.isRecording()) R.drawable.overlay_stop else R.drawable.overlay_record

    private fun updateMenuPosition() {
        val view = menuView ?: return
        val params = menuLayoutParams ?: return
        val bubbleParams = bubbleLayoutParams ?: return
        val bubbleSize = bubbleView?.width?.takeIf { it > 0 } ?: 56.dp
        val screenWidth = resources.displayMetrics.widthPixels
        val screenHeight = resources.displayMetrics.heightPixels
        val fixedGap = 18.dp
        val screenMargin = 12.dp
        val minimumMenuWidth = minOf(210.dp, (screenWidth - 2 * screenMargin).coerceAtLeast(1))

        view.measure(
            View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
            View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
        )

        val menuWidth = view.measuredWidth.takeIf { it > 0 } ?: 220.dp
        val rightSideX = bubbleParams.x + bubbleSize + fixedGap
        val bubbleCenterX = bubbleParams.x + (bubbleSize / 2)
        val isNearRightSide = bubbleCenterX > screenWidth * 0.62f
        val doesNotFitRight = rightSideX + menuWidth > screenWidth - screenMargin
        val shouldOpenLeft = isNearRightSide && doesNotFitRight
        val availableWidth = if (shouldOpenLeft) {
            (bubbleParams.x - fixedGap - screenMargin).coerceAtLeast(minimumMenuWidth)
        } else {
            (screenWidth - rightSideX - screenMargin).coerceAtLeast(minimumMenuWidth)
        }
        val resolvedMenuWidth = menuWidth.coerceIn(minimumMenuWidth, availableWidth)
        view.measure(
            View.MeasureSpec.makeMeasureSpec(resolvedMenuWidth, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec((screenHeight - 2 * screenMargin).coerceAtLeast(1), View.MeasureSpec.AT_MOST),
        )
        val menuHeight = view.measuredHeight
        params.height = menuHeight
        val nextX = if (shouldOpenLeft) {
            (bubbleParams.x - resolvedMenuWidth - fixedGap).coerceAtLeast(screenMargin)
        } else {
            rightSideX.coerceAtMost(screenWidth - resolvedMenuWidth - screenMargin)
        }
        val nextY =
            bubbleParams.y.coerceIn(screenMargin, (screenHeight - menuHeight - screenMargin).coerceAtLeast(screenMargin))

        params.width = resolvedMenuWidth
        params.x = nextX
        params.y = nextY
        windowManager?.updateViewLayout(view, params)
        menuBounds = rectOnScreen(view) ?: Rect(nextX, nextY, nextX + resolvedMenuWidth, nextY + menuHeight)
    }

    private fun removeMenu() {
        menuView?.let { view ->
            runCatching {
                windowManager?.removeView(view)
            }
        }
        menuView = null
        menuBounds = null
        trafficLightActionView = null
        trafficLightIconView = null
        recordingActionView = null
        recordingIconView = null
        menuLayoutParams = null
    }

    private fun removeBubble() {
        removeRemoveTarget()
        bubbleView?.let { view ->
            runCatching {
                windowManager?.removeView(view)
            }
        }
        bubbleView = null
        bubbleBounds = null
        bubbleLayoutParams = null
        windowManager = null
    }

    private fun rectOnScreen(view: View): Rect? {
        if (view.width <= 0 || view.height <= 0) return null
        val loc = IntArray(2)
        view.getLocationOnScreen(loc)
        return Rect(loc[0], loc[1], loc[0] + view.width, loc[1] + view.height)
    }

    private fun dispatchBubbleAction(action: String) {
        val launchIntent =
            packageManager.getLaunchIntentForPackage(packageName)?.apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
                addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtra(EXTRA_BUBBLE_ACTION, action)
            }

        if (launchIntent != null) {
            startActivity(launchIntent)
        }
    }

    private fun createNotification(): Notification {
        createNotificationChannel()

        val launchIntent =
            (packageManager.getLaunchIntentForPackage(packageName)
                ?: Intent(this, MainActivity::class.java)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }

        val contentPendingIntent =
            PendingIntent.getActivity(
                this,
                1001,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or pendingIntentImmutableFlag(),
            )

        val stopIntent =
            Intent(this, AppBubbleService::class.java).apply {
                action = ACTION_STOP
            }

        val stopPendingIntent =
            PendingIntent.getService(
                this,
                1002,
                stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or pendingIntentImmutableFlag(),
            )

        return NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification_brand)
            .setContentTitle(getString(R.string.app_bubble_notification_title))
            .setContentText(getString(R.string.app_bubble_notification_text))
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(contentPendingIntent)
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                getString(R.string.app_bubble_stop_action),
                stopPendingIntent,
            )
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }

        val manager = getSystemService(NotificationManager::class.java) ?: return
        val channel =
            NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                getString(R.string.app_bubble_notification_channel_name),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = getString(R.string.app_bubble_notification_channel_description)
                setShowBadge(false)
            }

        manager.createNotificationChannel(channel)
    }

    private fun resolveOverlayType(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
    }

    private fun pendingIntentImmutableFlag(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
    }

    private val Int.dp: Int
        get() = (this * resources.displayMetrics.density).toInt()

    companion object {
        private const val ACTION_START = "com.direcao_financeira.app_bubble.START"
        private const val ACTION_STOP = "com.direcao_financeira.app_bubble.STOP"
        const val ACTION_OPEN_JOURNEY_SHIFTS =
            "com.direcao_financeira.app_bubble.OPEN_JOURNEY_SHIFTS"
        const val ACTION_OPEN_JOURNEY_RIDES =
            "com.direcao_financeira.app_bubble.OPEN_JOURNEY_RIDES"
        const val ACTION_OPEN_JOURNEY_RECORDINGS =
            "com.direcao_financeira.app_bubble.OPEN_JOURNEY_RECORDINGS"
        const val ACTION_TOGGLE_TRAFFIC_LIGHT =
            "com.direcao_financeira.app_bubble.TOGGLE_TRAFFIC_LIGHT"
        const val ACTION_TOGGLE_RECORDING =
            "com.direcao_financeira.app_bubble.TOGGLE_RECORDING"
        private const val NOTIFICATION_CHANNEL_ID = "direcao_financeira_app_bubble"
        private const val NOTIFICATION_ID = 4021
        private const val PREFERENCES_NAME = "direcao_financeira_app_bubble"
        private const val KEY_BUBBLE_ENABLED = "bubble_enabled"
        const val EXTRA_BUBBLE_ACTION = "extra_bubble_action"

        @Volatile
        private var isRunning = false
        @Volatile
        private var bubbleBounds: Rect? = null
        @Volatile
        private var menuBounds: Rect? = null
        @Volatile
        private var removeTargetBounds: Rect? = null

        fun currentOverlayBounds(): List<Rect> = buildList {
            bubbleBounds?.let { add(Rect(it)) }
            menuBounds?.let { add(Rect(it)) }
            removeTargetBounds?.let { add(Rect(it)) }
        }

        fun start(context: Context) {
            val intent =
                Intent(context, AppBubbleService::class.java).apply {
                    action = ACTION_START
                }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            setBubbleEnabled(context, false)
            context.stopService(Intent(context, AppBubbleService::class.java))
        }

        fun isRunning(): Boolean = isRunning

        fun startIfEnabled(context: Context) {
            if (isBubbleEnabled(context) && Settings.canDrawOverlays(context)) {
                start(context)
            }
        }

        fun createOverlayPermissionIntent(context: Context): Intent {
            return Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:${context.packageName}"),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }

        private fun isBubbleEnabled(context: Context): Boolean {
            return context
                .getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_BUBBLE_ENABLED, false)
        }

        private fun setBubbleEnabled(context: Context, enabled: Boolean) {
            context
                .getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_BUBBLE_ENABLED, enabled)
                .apply()
        }
    }
}
