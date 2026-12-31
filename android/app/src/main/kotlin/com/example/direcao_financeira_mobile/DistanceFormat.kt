package com.example.direcao_financeira_mobile

import java.math.BigDecimal
import java.math.RoundingMode

internal object DistanceFormat {
    fun roundKm(value: Double): Double {
        if (!value.isFinite()) return 0.0
        return BigDecimal.valueOf(value)
            .setScale(3, RoundingMode.HALF_UP)
            .toDouble()
    }

    fun formatKm(value: Any?): String {
        val number = when (value) {
            is Number -> value.toDouble()
            is String -> value.trim().replace(',', '.').toDoubleOrNull()
            else -> null
        } ?: return value?.toString()?.replace('.', ',').orEmpty()
        if (!number.isFinite()) return "0,0"

        val rounded = BigDecimal.valueOf(number)
            .setScale(2, RoundingMode.HALF_UP)
            .toPlainString()
        val compact = if (rounded.endsWith("0")) rounded.dropLast(1) else rounded
        return compact.replace('.', ',')
    }
}
