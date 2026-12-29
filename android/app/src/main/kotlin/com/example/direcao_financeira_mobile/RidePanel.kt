package com.example.direcao_financeira_mobile

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.text.InputType
import android.view.*
import android.widget.*
import androidx.core.graphics.PathParser
import java.util.Locale

/** Stateless renderer. The service owns the trip and window lifecycle. */
internal class RidePanel(
    private val ctx: Context,
    private val ride: Map<*, *>,
    private val toggle: () -> Unit,
    private val send: (String, Map<String, Any>) -> Unit,
) {
    private val ink = Color.rgb(16, 21, 30)
    private val surface = Color.rgb(30, 38, 51)
    private val edge = Color.rgb(53, 65, 82)
    private val muted = Color.rgb(166, 180, 199)
    private val mint = Color.rgb(83, 234, 176)
    private val blue = Color.rgb(117, 181, 255)
    private val amber = Color.rgb(255, 198, 98)
    private val phase = ride["phase"]
    private val pickupStarted = phase == "ACCEPTED" && ride["pickupStarted"] == true
    private val photo = ride["photo"] == true
    private val preview = ride["preview"] == true
    private val nextRide = ride["nextRide"] as? Map<*, *>
    private val ambiguousOffers =
        (ride["ambiguousOffers"] as? List<*>)?.mapNotNull { it as? Map<*, *> }.orEmpty()
    private val status = when {
        ambiguousOffers.isNotEmpty() -> "Confirmar corrida"
        preview -> "Embarque detectado"
        phase == "IN_PROGRESS" -> "Em viagem"
        phase == "AWAITING_PAYMENT" -> "Confirmar valor"
        pickupStarted -> "Até o embarque"
        else -> "Aceita"
    }
    private val accent = when {
        ambiguousOffers.isNotEmpty() -> amber
        phase == "IN_PROGRESS" -> blue
        phase == "AWAITING_PAYMENT" -> amber
        else -> mint
    }
    private val br = Locale.forLanguageTag("pt-BR")
    private fun money(value: Any?) = String.format(br, "%.2f", (value as Number).toDouble() / 100)
    private fun dp(n: Int) = (n * ctx.resources.displayMetrics.density + .5f).toInt()
    private fun shape(color: Int, radius: Int, border: Int? = null) = GradientDrawable().apply {
        cornerRadius = dp(radius).toFloat()
        setColor(color)
        if (border != null) setStroke(dp(1), border)
    }
    private fun View.touch(color: Int, radius: Int, border: Int? = null, click: () -> Unit) {
        background = RippleDrawable(ColorStateList.valueOf(0x30ffffff), shape(color, radius, border), shape(Color.WHITE, radius))
        setOnClickListener { click() }
    }
    private fun View.pad(x: Int, y: Int = x) = setPadding(dp(x), dp(y), dp(x), dp(y))
    private fun group(vertical: Boolean = false) = LinearLayout(ctx).apply {
        orientation = if (vertical) LinearLayout.VERTICAL else LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
    }
    private fun LinearLayout.gap(n: Int) = addView(Space(ctx), dp(n), dp(n))
    private fun LinearLayout.flex(v: View) = addView(v, LinearLayout.LayoutParams(0, -2, 1f))
    private fun label(value: String, size: Int, color: Int = Color.WHITE, bold: Boolean = false) = TextView(ctx).apply {
        text = value
        textSize = size.toFloat()
        setTextColor(color)
        includeFontPadding = false
        typeface = Typeface.create(if (bold) "sans-serif-medium" else "sans-serif", Typeface.NORMAL)
    }
    private fun icon(path: String, tint: Int, size: Int = 20) = object : View(ctx) {
        val drawing = PathParser.createPathFromPathData(path)
        val pen = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = tint
            style = Paint.Style.STROKE
            strokeWidth = 1.85f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        override fun onMeasure(w: Int, h: Int) = setMeasuredDimension(dp(size), dp(size))
        override fun onDraw(canvas: Canvas) {
            canvas.scale(width / 24f, height / 24f)
            canvas.drawPath(drawing, pen)
        }
    }
    private val car = "M3 11L5.4 5.8Q6 4 8 4H16Q18 4 18.6 5.8L21 11V18H3ZM3 11H21M6 14.5H8M16 14.5H18M5 18V20M19 18V20"
    private val down = "M6 9L12 15L18 9"
    private val check = "M4 12L10 18L20 6"
    private val flag = "M5 21V4Q9 1 13 4T21 4V14Q17 17 13 14T5 14"
    private val play = "M7 4L20 12L7 20Z"
    private val clock = "M12 2A10 10 0 1 0 12 22A10 10 0 1 0 12 2M12 6V12L16 14"
    private val route = "M7 5H17A3.5 3.5 0 0 1 17 12H7A3.5 3.5 0 0 0 7 19H17M3 5A2 2 0 1 0 7 5A2 2 0 1 0 3 5M17 19A2 2 0 1 0 21 19A2 2 0 1 0 17 19"
    private fun badge() = FrameLayout(ctx).apply {
        background = shape(accent and 0xffffff or 0x20000000, 13)
        pad(9)
        addView(icon(car, accent, 22))
    }

    fun compact() = group().apply {
        touch(ink, 30, edge, toggle)
        pad(8, 7)
        addView(badge())
        gap(9)
        addView(group(true).apply {
            val title = when {
                ambiguousOffers.isNotEmpty() -> "${ambiguousOffers.size} ofertas"
                preview -> if (ride["minutes"] != null && ride["km"] != null) {
                    "${ride["minutes"]} min · ${ride["km"].toString().replace('.', ',')} km"
                } else "Embarque"
                else -> "R$ ${money(ride["amount"])}"
            }
            addView(label(title, 15, Color.WHITE, true), -2, -2)
            gap(1)
            val baseCaption = when {
                ambiguousOffers.isNotEmpty() -> "Selecionar corrida"
                preview -> "${ride["platform"] ?: "Uber"} · Embarque"
                nextRide != null -> "$status · +1 próx"
                else -> status
            }
            addView(label(if (photo) "Teste · $baseCaption" else baseCaption, 11, accent, true), -2, -2)
        })
        gap(5)
        addView(icon("M15 6L9 12L15 18", muted, 16))
        gap(2)
    }

    fun expanded(payment: Boolean) = group(true).apply {
        background = shape(ink, 24, edge)
        pad(18, 16)
        addView(group().apply {
            addView(badge())
            gap(11)
            flex(group(true).apply {
                val titleText = when {
                    ambiguousOffers.isNotEmpty() -> "Qual corrida foi aceita?"
                    payment -> "Pagamento"
                    else -> ride["platform"].toString()
                }
                addView(label(titleText, 18, Color.WHITE, true))
                gap(2)
                addView(label(if (photo) "Simulação · Google Fotos" else status, 12, accent, true))
            })
            addView(FrameLayout(ctx).apply {
                contentDescription = "Recolher corrida"
                pad(12)
                touch(surface, 24, click = toggle)
                addView(icon(down, Color.WHITE))
            })
        })
        gap(18)
        when {
            ambiguousOffers.isNotEmpty() -> ambiguousSelection()
            preview -> pickup()
            payment -> paymentForm()
            else -> details()
        }
    }

    private fun LinearLayout.ambiguousSelection() {
        addView(label("Mais de uma oferta compatível. Selecione manualmente:", 13, muted))
        gap(12)
        ambiguousOffers.forEach { candidate ->
            addView(group(true).apply {
                touch(surface, 14, edge) {
                    val candidateId = candidate["id"]
                    if (candidateId != null) {
                        send(
                            "confirmManualMatch",
                            mapOf("id" to candidateId, "photo" to (candidate["photo"] == true)),
                        )
                    }
                }
                pad(12)
                addView(group().apply {
                    flex(label(candidate["platform"]?.toString() ?: "App", 15, Color.WHITE, true))
                    addView(label("R$ ${money(candidate["amount"])}", 16, mint, true))
                })
                val origin = candidate["origin"]?.toString().orEmpty()
                if (origin.isNotBlank()) {
                    gap(4)
                    addView(label(origin, 12, muted).apply { maxLines = 2 })
                }
            })
            gap(8)
        }
        gap(6)
        addView(label("Ignorar por enquanto", 13, muted, true).apply {
            minHeight = dp(44)
            gravity = Gravity.CENTER
            touch(ink, 12) { send("closePreview", emptyMap()) }
        })
    }

    private fun LinearLayout.pickup() {
        addView(group(true).apply {
            background = shape(surface, 16)
            pad(14)
            addView(label("Até o embarque", 13, muted))
            gap(6)
            val metrics = if (ride["minutes"] != null && ride["km"] != null) {
                "${ride["minutes"]} min   ·   ${ride["km"].toString().replace('.', ',')} km"
            } else ride["address"]?.toString()?.replaceFirstChar { it.uppercase() } ?: "Embarque detectado"
            addView(label(metrics, 20, mint, true))
        })
        gap(16)
        val hint = if (photo) "Para testar a corrida completa, abra a oferta e depois o print de embarque em até 45 segundos."
        else "Ainda não foi possível identificar a oferta desta corrida."
        addView(label(hint, 14, muted))
        gap(18)
        button("Fechar", check) { send("closePreview", emptyMap()) }
    }

    private fun LinearLayout.navigationButtons() {
        val address = RideNavigation.address(ride)
        gap(10)
        if (address == null) {
            addView(label("Endereço indisponível para navegação", 13, amber))
            return
        }
        val place = if (pickupStarted) "embarque" else "destino"
        addView(group().apply {
            RideNavigation.entries.forEachIndexed { index, app ->
                if (index > 0) gap(9)
                val drawable = try {
                    ctx.packageManager.getApplicationIcon(app.packageName)
                } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
                    null
                }
                flex(group().apply {
                    minimumHeight = dp(50)
                    gravity = Gravity.CENTER
                    contentDescription = "Abrir $place no ${app.title}"
                    val waze = app == RideNavigation.WAZE
                    touch(
                        if (waze) Color.rgb(19, 49, 66) else surface, 14,
                        if (waze) Color.rgb(42, 95, 119) else edge,
                    ) {
                        if (MapsIntentFactory.openRoute(ctx, app, address)) toggle()
                        else Toast.makeText(ctx, "Não foi possível abrir ${app.title}.", Toast.LENGTH_SHORT).show()
                    }
                    if (drawable != null) {
                        addView(ImageView(ctx).apply { setImageDrawable(drawable) }, dp(28), dp(28))
                    } else {
                        addView(
                            icon(
                                if (waze) "M3 10L21 3L14 21L11 13Z"
                                else "M12 22Q4 13 4 9A8 8 0 1 1 20 9Q20 13 12 22M9 9A3 3 0 1 0 15 9A3 3 0 1 0 9 9",
                                if (waze) Color.rgb(85, 212, 255) else mint, 22,
                            ),
                        )
                    }
                    gap(7)
                    addView(label(app.title, 15, Color.WHITE, true))
                })
            }
        })
    }

    private fun LinearLayout.details() {
        addView(group().apply {
            background = shape(surface, 16)
            pad(14)
            flex(group(true).apply {
                addView(label("Valor da oferta", 12, muted))
                gap(4)
                addView(label("R$ ${money(ride["amount"])}", 25, mint, true))
            })
            gap(4)
            addView(group(true).apply {
                fun metric(path: String, value: String) = addView(group().apply {
                    addView(icon(path, muted, 16))
                    gap(7)
                    addView(label(value, 14, Color.WHITE, true))
                }, -2, -2)
                metric(route, "${ride["km"].toString().replace('.', ',')} km")
                gap(8)
                metric(clock, "${ride["minutes"]} min")
            })
        })
        gap(19)
        val places = group(true)
        val endLabel = label("Destino", 12, if (phase == "IN_PROGRESS") blue else muted)
        places.apply {
            addView(label("Embarque", 12, if (pickupStarted) mint else muted))
            gap(4)
            addView(label(ride["origin"].toString(), 15, Color.WHITE, true))
            if (pickupStarted) navigationButtons()
            gap(16)
            addView(endLabel)
            gap(4)
            addView(label(ride["destination"].toString(), 15, Color.WHITE, true))
            if (phase == "IN_PROGRESS") navigationButtons()
        }
        addView(group().apply {
            addView(object : View(ctx) {
                val pen = Paint(Paint.ANTI_ALIAS_FLAG)
                override fun onDraw(canvas: Canvas) {
                    val x = width / 2f
                    val y = endLabel.top + dp(8).toFloat()
                    pen.color = edge
                    pen.strokeWidth = dp(2).toFloat()
                    canvas.drawLine(x, dp(8).toFloat(), x, y, pen)
                    pen.color = mint
                    canvas.drawCircle(x, dp(8).toFloat(), dp(6).toFloat(), pen)
                    pen.color = ink
                    canvas.drawCircle(x, dp(8).toFloat(), dp(3).toFloat(), pen)
                    pen.color = blue
                    canvas.drawRoundRect(x - dp(5), y - dp(5), x + dp(5), y + dp(5), 4f, 4f, pen)
                }
            }, dp(18), -1)
            gap(10)
            flex(places)
        })
        gap(22)
        if (phase == "ACCEPTED") {
            if (pickupStarted) {
                button("Iniciar destino", play) { send("start", emptyMap()) }
            } else {
                button("Iniciar corrida", play) { send("pickup", emptyMap()) }
            }
            gap(9)
        }
        button("Finalizar corrida", flag, phase != "ACCEPTED") {
            if (phase == "AWAITING_PAYMENT") send("options", emptyMap())
            else send("end", mapOf("openPayment" to true))
        }
        if (ride["payment"] == null) {
            gap(6)
            addView(label(if (photo) "Fechar teste" else "Voltar para pendente", 13, muted, true).apply {
                minHeight = dp(44)
                gravity = Gravity.CENTER
                touch(ink, 12) { send("dismiss", emptyMap()) }
            })
        }
        nextRide?.let { next ->
            gap(12)
            addView(View(ctx).apply { setBackgroundColor(edge) }, -1, dp(1))
            gap(12)
            addView(group(true).apply {
                background = shape(surface, 16, edge)
                pad(12)
                addView(label("PRÓXIMA CORRIDA", 11, amber, true))
                gap(6)
                addView(group().apply {
                    flex(label(next["platform"]?.toString() ?: "App", 15, Color.WHITE, true))
                    addView(label("R$ ${money(next["amount"])}", 16, mint, true))
                })
                gap(4)
                addView(label("Aguardando início", 12, muted))
                val nextOrigin = next["origin"]?.toString().orEmpty()
                if (nextOrigin.isNotBlank()) {
                    gap(4)
                    addView(label("Embarque: $nextOrigin", 12, Color.WHITE).apply { maxLines = 2 })
                }
                val nextDest = next["destination"]?.toString().orEmpty()
                if (nextDest.isNotBlank()) {
                    gap(2)
                    addView(label("Destino: $nextDest", 12, muted).apply { maxLines = 2 })
                }
                gap(8)
                addView(label("Cancelar próxima corrida", 12, amber, true).apply {
                    minHeight = dp(36)
                    gravity = Gravity.CENTER
                    touch(ink, 10) {
                        val nextId = next["id"]
                        if (nextId != null) send("cancelNext", mapOf("id" to nextId))
                    }
                })
            })
        }
    }

    private fun LinearLayout.button(title: String, path: String, primary: Boolean = true, click: () -> Unit) {
        val tint = if (primary) ink else Color.WHITE
        addView(group().apply {
            gravity = Gravity.CENTER
            minimumHeight = dp(52)
            pad(8)
            touch(if (primary) mint else surface, 15, click = click)
            addView(icon(path, tint))
            gap(9)
            addView(label(title, 16, tint, true))
        })
    }

    private val methods = linkedMapOf(
        "CARD" to ("Cartão" to "M3 5H21V19H3ZM3 10H21M7 15H10"),
        "CASH" to ("Dinheiro" to "M2 5H22V19H2ZM9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12M5 12H5.1M19 12H19.1"),
        "PIX" to ("Pix" to "M2 12L12 2L22 12L12 22ZM6 8H8L12 12L16 8H18M6 16H8L12 12L16 16H18"),
        "VOUCHER" to ("Voucher" to "M3 5H21V9A3 3 0 0 0 21 15V19H3V15A3 3 0 0 0 3 9ZM15 5V8M15 11V13M15 16V19"),
    )

    private fun LinearLayout.paymentForm() {
        val saved = ride["payment"] as? Map<*, *>
        val amount = EditText(ctx).apply {
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
            setText(money(ride["amount"]))
            contentDescription = "Valor recebido em reais"
            textSize = 28f
            setTextColor(mint)
            setSelectAllOnFocus(true)
            background = null
            pad(0)
            isSingleLine = true
            imeOptions = android.view.inputmethod.EditorInfo.IME_ACTION_DONE
        }
        if (saved != null) {
            addView(label(if (ride["posted"] == true) "Entrada registrada. Falta finalizar a corrida." else "Pagamento sem confirmação", 15, amber))
            gap(14)
            addView(label("${methods[saved["method"]]?.first}  ·  R$ ${money(saved["amount"])}", 20, Color.WHITE, true))
            gap(18)
            button("Tentar novamente", check) { send("confirm", emptyMap()) }
            return
        }
        val accounts = ride["accounts"] as? Map<*, *> ?: emptyMap<String, String>()
        val categories = ride["categories"] as? Map<*, *> ?: emptyMap<String, String>()
        if (!photo && (accounts.isEmpty() || categories.isEmpty())) {
            addView(label("Cadastre uma conta e uma categoria de entrada para continuar.", 15, amber))
            return
        }
        addView(group(true).apply {
            background = shape(surface, 16)
            pad(15, 12)
            addView(label(if (photo) "Valor simulado" else "Valor recebido", 13, muted))
            gap(3)
            addView(group().apply {
                addView(label("R$ ", 21, mint, true))
                if (photo) addView(label(money(ride["amount"]), 28, mint, true))
                else {
                    flex(amount)
                    addView(icon("M4 16L16 4L20 8L8 20L3 21ZM13 7L17 11", muted, 18))
                    setOnClickListener {
                        amount.requestFocus()
                        ctx.getSystemService(android.view.inputmethod.InputMethodManager::class.java).showSoftInput(amount, 0)
                    }
                }
            })
        })
        gap(18)
        addView(label("Forma de pagamento", 14, Color.WHITE, true))
        val picks = mutableMapOf<String, String>()
        val refreshers = mutableMapOf<String, () -> Unit>()

        methods.keys.chunked(2).forEach { pair ->
            gap(9)
            addView(group().apply {
                pair.forEachIndexed { i, key ->
                    if (i == 1) gap(9)
                    val (name, path) = methods.getValue(key)
                    val chip = group().apply {
                        minimumHeight = dp(48)
                        gravity = Gravity.CENTER
                        addView(icon(path, mint, 19))
                        gap(7)
                        addView(label(name, 14, Color.WHITE, true))
                    }

                    flex(chip)
                    refreshers[key] = {
                        val selected = picks["method"] == key
                        chip.isSelected = selected
                        chip.touch(if (selected) Color.rgb(18, 61, 53) else surface, 13, if (selected) mint else edge) {
                            picks["method"] = key
                            val defaults = (ride["defaults"] as? Map<*, *>)?.get(key) as? Map<*, *>
                            for (field in listOf("account", "category")) {
                                picks[field] = defaults?.get(field)?.toString().orEmpty()
                            }
                            refreshers.values.forEach { it() }
                        }
                    }
                }
            })
        }
        gap(14)
        fun choice(title: String, key: String, options: Map<*, *>) {
            val value = label("", 14, Color.WHITE, true).apply {
                gravity = Gravity.END
                maxLines = 2
                ellipsize = android.text.TextUtils.TruncateAt.END
            }
            val field = group().apply {
                minimumHeight = dp(48)
                pad(12, 7)
                addView(label(title, 14, muted))
                gap(8)
                flex(value)
                gap(7)
                addView(icon(down, muted, 17))
            }
            refreshers[key] = { value.text = options[picks[key]]?.toString() ?: "Selecionar" }
            field.touch(surface, 12) {
                val keys = options.keys.map { it.toString() }
                val popup = PopupMenu(ctx, field)
                keys.forEachIndexed { i, id -> popup.menu.add(0, i, 0, options[id].toString()) }
                popup.setOnMenuItemClickListener {
                    picks[key] = keys[it.itemId]
                    refreshers.getValue(key)()
                    true
                }
                popup.show()
            }
            addView(field)
            gap(8)
        }
        if (!photo) {
            choice("Conta", "account", accounts)
            choice("Categoria", "category", categories)
        } else addView(label("Nenhum valor será lançado.", 13, muted).apply { gravity = Gravity.CENTER })
        refreshers.values.forEach { it() }
        gap(12)
        button(if (photo) "Concluir simulação" else "Confirmar e lançar entrada", check) {
            val raw = amount.text.toString().trim().replace(',', '.')
            val cents = if (Regex("""\d{1,6}(\.\d{1,2})?""").matches(raw)) raw.toBigDecimal().movePointRight(2).toInt() else 0
            val method = picks["method"]
            fun warn(text: String) = Toast.makeText(ctx, text, Toast.LENGTH_SHORT).show()
            when {
                method == null -> warn("Selecione a forma de pagamento.")
                photo -> send("confirm", mapOf("method" to method))
                cents <= 0 -> warn("Confira o valor recebido.")
                !accounts.containsKey(picks["account"]) || !categories.containsKey(picks["category"]) ->
                    warn("Selecione a conta e a categoria.")
                else -> send(
                    "confirm",
                    mapOf(
                        "amount" to cents, "method" to method,
                        "account" to picks.getValue("account").toInt(),
                        "category" to picks.getValue("category").toInt(),
                    ),
                )
            }
        }
    }
}
