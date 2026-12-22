package com.example.direcao_financeira_mobile

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.*
import java.util.Locale

internal class ActiveRideOverlay(
    private val context: Context,
    private val finish: (Long, String, (Boolean) -> Unit) -> Unit,
    private val dismiss: (Long) -> Unit,
) {
    private val windows = context.getSystemService(WindowManager::class.java)
    private var view: View? = null
    private fun dp(value: Int) = (value * context.resources.displayMetrics.density).toInt()

    fun hide() {
        view?.let { runCatching { windows.removeView(it) } }
        view = null
    }

    fun show(ride: ActiveRideTracker.Ride, expanded: Boolean = false) {
        hide()
        val data = ride.data
        val platform = data["platform_name"]
        val panel = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            val pad = dp(if (expanded) 14 else 8)
            setPadding(pad, pad, pad, pad)
            background = GradientDrawable().apply {
                setColor(Color.rgb(18, 37, 48))
                cornerRadius = dp(18).toFloat()
                setStroke(dp(1), Color.rgb(75, 220, 178))
            }
        }
        fun label(value: String, size: Float = 14f) = TextView(context).apply {
            text = value
            textSize = size
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            maxLines = 3
            panel.addView(this)
        }
        if (!expanded) {
            label("●  $platform").apply {
                minHeight = dp(32)
                minWidth = dp(40)
            }
            panel.contentDescription = "Ver corrida ativa da $platform"
            panel.setOnClickListener { show(ride, true) }
        } else {
            val minutes = (SystemClock.elapsedRealtime() - ride.started) / 60000
            label("$platform  •  "+data["valor_bruto"], 20f)
            val km = (data["km_total"] as? Number)?.toDouble()
            val distance = km?.let { String.format(Locale("pt", "BR"), "%.1f km", it) } ?: ""
            label("$distance  •  "+data["minutos_total"]+" min previstos\nAtiva há $minutes min")
            listOf("origin_address", "destination_address").forEach { key ->
                data[key]?.toString()?.takeIf { it.isNotBlank() }?.let { label(it) }
            }
            val choices = listOf("CARD", "CASH", "PIX", "VOUCHER")
            label("Forma de pagamento")
            val payment = RadioGroup(context).apply {
                listOf("Cartão", "Dinheiro", "Pix", "Voucher").forEachIndexed { index, name ->
                    addView(RadioButton(context).apply {
                        id = index + 1
                        text = name
                        setTextColor(Color.WHITE)
                        buttonTintList = android.content.res.ColorStateList.valueOf(Color.WHITE)
                    }, -1, dp(44))
                }
                panel.addView(this)
            }
            val status = label("")
            fun action(title: String) = Button(context).apply {
                text = title
                isAllCaps = false
                panel.addView(this, -1, -2)
            }
            val submit = action("Finalizar Corrida")
            val collapse = action("Recolher")
            val close = action("Dispensar sem finalizar")
            collapse.setOnClickListener { show(ride) }
            close.setOnClickListener { dismiss(ride.id) }
            submit.setOnClickListener {
                val code = choices.getOrNull(payment.checkedRadioButtonId - 1)
                if (code == null) {
                    status.text = "Selecione a forma de pagamento"
                    return@setOnClickListener
                }
                val controls = listOf(submit, collapse, close) + choices.indices.map { payment.getChildAt(it) }
                controls.forEach { it.isEnabled = false }
                status.text = "Finalizando…"
                finish(ride.id, code) { ok ->
                    if (!ok) {
                        status.text = "Falha ao finalizar. Confira a aba Corridas."
                        controls.forEach { it.isEnabled = true }
                    }
                }
            }
        }
        val root = if (expanded) ScrollView(context).apply { addView(panel) } else panel
        val params = WindowManager.LayoutParams(
            if (expanded) dp(292).coerceAtMost(context.resources.displayMetrics.widthPixels) else -2, -2,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_SECURE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = if (expanded) Gravity.CENTER else Gravity.CENTER_VERTICAL or Gravity.END
            x = if (expanded) 0 else dp(6)
        }
        runCatching { windows.addView(root, params) }.onSuccess { view = root }
    }
}
