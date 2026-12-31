package com.example.direcao_financeira_mobile

import android.content.Context
import android.graphics.PixelFormat
import android.graphics.Rect
import android.view.*
import android.widget.*
import io.flutter.plugin.common.MethodChannel

internal class ActiveRideOverlay(
    private val context: Context,
    private val onRideMatched: ((String) -> Unit)? = null,
    private val channel: () -> MethodChannel?,
) {
    private val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var root: View? = null
    @Volatile private var lastWindowBounds: Rect? = null
    private var ride: Map<*, *> = emptyMap<Any, Any>()
    @Volatile var trackingLive = false
        private set
    private var busy = false
    private var expanded = false
    private var position = 0
    private var generation = 0
    private val handler = android.os.Handler(context.mainLooper)
    private var dismissedUntil = 0L
    private var pendingAmbiguous: Map<*, *>? = null
    private val expirePreview = Runnable {
        if (ride["preview"] == true && !expanded) hide()
    }
    private val attached get() = root?.isAttachedToWindow == true
    val stateLabel: String
        get() = when {
            !attached -> "Oculto"
            pendingAmbiguous != null -> "Seleção manual"
            ride["preview"] == true -> "Prévia de embarque"
            ride["nextRide"] != null -> "Ativa + próxima"
            ride["id"] != null -> "Ativa (${ride["phase"]})"
            else -> "Visível"
        }

    private fun dp(n: Int) = (n * context.resources.displayMetrics.density).toInt()
    private fun toast(text: String) = Toast.makeText(context, text, Toast.LENGTH_LONG).show()
    private fun remove() { root?.let { runCatching { wm.removeViewImmediate(it) } }; root = null; lastWindowBounds = null }
    fun currentWindowBounds(): Rect? = lastWindowBounds?.let { Rect(it) }
    private fun syncWindowBounds(view: View) {
        if (root !== view || view.width <= 0 || view.height <= 0) return
        val loc = IntArray(2)
        view.getLocationOnScreen(loc)
        lastWindowBounds = Rect(loc[0], loc[1], loc[0] + view.width, loc[1] + view.height)
    }
    fun hide() { handler.removeCallbacks(expirePreview); generation++; busy=false; trackingLive=false; remove(); ride = emptyMap<Any,Any>(); expanded = false }
    fun show(value: Map<*, *>?) {
        if (!SettingsManager.shouldShowTrafficLight() || value == null) { hide(); return }
        if (value["id"] == null) {
            if (ride["preview"] != true && pendingAmbiguous == null) hide()
            return
        }
        pendingAmbiguous = null
        val prevNext = (ride["nextRide"] as? Map<*, *>)?.get("id")
        val newNext = (value["nextRide"] as? Map<*, *>)?.get("id")
        if (ride["id"] == value["id"] && ride["phase"] == value["phase"] &&
            ride["pickupStarted"] == value["pickupStarted"] &&
            prevNext == newNext && attached) return
        ride = value
        render(expanded && ride["payment"] != null)
    }

    fun showAmbiguousSelection(candidates: List<Map<*, *>>, platform: String, photo: Boolean) {
        if (!SettingsManager.shouldShowTrafficLight() || candidates.isEmpty()) return
        val selector = mapOf(
            "platform" to platform,
            "photo" to photo,
            "ambiguousOffers" to candidates,
        )
        pendingAmbiguous = selector
        render(open = true, payment = false, overrideRide = selector)
    }

    fun navigation(signal: Map<String,Any>) {
        if (!SettingsManager.shouldShowTrafficLight()) return
        val platform = signal["platform"]?.toString() ?: return
        if (platform == "Uber" || platform == "99") {
            if (ride["id"] != null) {
                if (!attached) render(false)
                // Always forward to Flutter so a next ride can be matched even during an active ride!
                if (!busy) request("onPickupNavigation", signal)
                return
            }
            // Navigation can arrive before persistence or after the offer cache expires.
            // The preview has no ride ID and cannot invoke any settlement action.
            if (android.os.SystemClock.elapsedRealtime() >= dismissedUntil) {
                val preview = signal + ("preview" to true)
                if (!attached || (!expanded && ride != preview)) {
                    ride = preview
                    render(false)
                }
                handler.removeCallbacks(expirePreview)
                handler.postDelayed(expirePreview, 90_000)
            }
        }
        if (!busy) request("onPickupNavigation", signal)
    }
    fun restore() { if (!attached && !busy) action("restore") }
    private fun action(name: String, extra: Map<String,Any> = emptyMap()) {
        request("rideAction", mapOf("action" to name, "id" to ride["id"]) + extra)
    }
    private fun request(method: String, args: Map<String,Any?>) {
        val bridge = channel() ?: return
        if (busy) return
        busy = true
        val requestId = ++generation
        val timeout = Runnable {
            if (generation == requestId && busy) {
                busy = false
                toast("Sem resposta do aplicativo. Confira a conexão.")
            }
        }
        handler.postDelayed(timeout, 30000)
        bridge.invokeMethod(method,args,object : MethodChannel.Result {
            override fun success(result: Any?) {
                handler.removeCallbacks(timeout)
                if (generation != requestId) return
                busy = false
                val value = result as? Map<*,*> ?: return
                if (value["error"] != null) {
                    toast(value["error"].toString())
                    if(value["payment"]!=null && ride["id"]!=null) {
                        ride = mutableMapOf<Any?,Any?>().apply { putAll(ride); putAll(value) }
                        render(true, true)
                    }
                    return
                }
                if (value["ambiguousOffers"] is List<*>) {
                    @Suppress("UNCHECKED_CAST")
                    val candidates = (value["ambiguousOffers"] as List<*>).mapNotNull { it as? Map<*, *> }
                    if (candidates.isNotEmpty()) {
                        showAmbiguousSelection(
                            candidates,
                            value["platform"]?.toString() ?: "App",
                            value["photo"] == true,
                        )
                    }
                    return
                }
                if (ride["preview"] == true && value["id"] == null) return
                if (value["message"] != null) toast(value["message"].toString())
                if (!SettingsManager.shouldShowTrafficLight() || value["id"] == null) { hide(); return }
                val prevId = ride["id"]
                val prevNextId = (ride["nextRide"] as? Map<*, *>)?.get("id")
                pendingAmbiguous = null
                ride = value
                if (method == "onPickupNavigation") {
                    val newNext = value["nextRide"] as? Map<*, *>
                    val matchedPlatform = when {
                        prevId != null && prevId == value["id"] && newNext?.get("id") != prevNextId ->
                            newNext?.get("platform")?.toString()
                        else -> value["platform"]?.toString()
                    }
                    if (!matchedPlatform.isNullOrBlank()) onRideMatched?.invoke(matchedPlatform)
                }
                if(args["openPayment"]==true) {
                    render(true)
                    action("options")
                    return
                }
                render(args["action"] == "options" || (expanded && args["action"] != "restore"),args["action"] == "options")
            }
            override fun error(code:String,message:String?,details:Any?) { busy=false; toast("Falha ao atualizar a corrida") }
            override fun notImplemented() { busy=false }
        })
    }

    private fun render(open: Boolean, payment: Boolean = false, overrideRide: Map<*, *>? = null) {
        remove()
        expanded = open
        val shownRide = overrideRide ?: ride
        val photo = shownRide["photo"] == true
        trackingLive = !photo && ride["id"] != null
        val preview = shownRide["preview"] == true
        val isAmbiguous = overrideRide != null && overrideRide["ambiguousOffers"] != null
        val panel = RidePanel(context, shownRide, {
            if (isAmbiguous) {
                pendingAmbiguous = null
                if (ride["id"] != null) render(false) else hide()
            } else if (preview || !busy) {
                render(!open)
                if (preview && open) {
                    handler.removeCallbacks(expirePreview)
                    handler.postDelayed(expirePreview, 90_000)
                }
            }
        }) { name, extra ->
            when {
                name == "confirmManualMatch" -> {
                    pendingAmbiguous = null
                    request("rideAction", mapOf("action" to "confirmManualMatch") + extra)
                }
                isAmbiguous -> {
                    pendingAmbiguous = null
                    if (ride["id"] != null) render(false) else hide()
                }
                preview -> {
                    dismissedUntil = android.os.SystemClock.elapsedRealtime() + 30_000
                    hide()
                }
                !busy -> action(name, extra)
            }
        }
        val box = if (open) panel.expanded(payment) else panel.compact()
        val metrics=context.resources.displayMetrics
        val view=if(open) ScrollView(context).apply { addView(box) } else box
        val params=WindowManager.LayoutParams(
            if(open) minOf(dp(356),metrics.widthPixels-dp(24)) else -2,-2,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or (if(payment) 0 else WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE),
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity=if(open) Gravity.CENTER else Gravity.END or Gravity.CENTER_VERTICAL
            x=if(open) 0 else dp(10)
            y=if(open) 0 else position
            if (open) {
                flags = flags or WindowManager.LayoutParams.FLAG_DIM_BEHIND
                dimAmount = 0.5f
            }
            softInputMode=WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        }
        if(!open) {
            var down=0f
            var start=0
            var moved=false
            box.setOnTouchListener { v,e->
                when(e.actionMasked){
                    MotionEvent.ACTION_DOWN->{down=e.rawY;start=position;moved=false}
                    MotionEvent.ACTION_MOVE->if(kotlin.math.abs(e.rawY-down)>dp(6)){
                        moved=true
                        val limit=(metrics.heightPixels/2-dp(64)).coerceAtLeast(0)
                        position=(start+e.rawY.toInt()-down.toInt()).coerceIn(-limit,limit)
                        params.y=position; wm.updateViewLayout(view,params); syncWindowBounds(view)
                    }
                    MotionEvent.ACTION_UP->if(!moved)v.performClick()
                }
                true
            }
        }
        view.addOnLayoutChangeListener { v, _, _, _, _, _, _, _, _ ->
            syncWindowBounds(v)
        }
        runCatching {
            wm.addView(view, params)
            root = view
            view.post { syncWindowBounds(view) }
        }.onFailure {
            android.util.Log.w("ActiveRideOverlay", "Falha ao abrir painel", it)
            toast("Não foi possível mostrar a corrida")
        }
    }
}
