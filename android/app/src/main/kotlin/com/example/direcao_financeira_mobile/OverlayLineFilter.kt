package com.example.direcao_financeira_mobile

import com.example.direcao_financeira_mobile.parsers.MoveSjParser

internal data class ScreenBounds(
    val left: Int,
    val top: Int,
    val right: Int,
    val bottom: Int,
) {
    val isValid: Boolean
        get() = right > left && bottom > top

    fun containsCenter(x: Int, y: Int): Boolean =
        isValid && x >= left && x < right && y >= top && y < bottom
}

internal object OverlayLineFilter {
    fun scale(
        bounds: ScreenBounds,
        screenWidth: Int,
        screenHeight: Int,
        imageWidth: Int,
        imageHeight: Int,
    ): ScreenBounds {
        if (!bounds.isValid ||
            screenWidth <= 0 ||
            screenHeight <= 0 ||
            imageWidth <= 0 ||
            imageHeight <= 0
        ) {
            return ScreenBounds(0, 0, 0, 0)
        }
        val scaleX = imageWidth.toFloat() / screenWidth.toFloat()
        val scaleY = imageHeight.toFloat() / screenHeight.toFloat()
        return ScreenBounds(
            left = (bounds.left * scaleX).toInt(),
            top = (bounds.top * scaleY).toInt(),
            right = (bounds.right * scaleX).toInt(),
            bottom = (bounds.bottom * scaleY).toInt(),
        )
    }

    fun filter(
        lines: List<MoveSjParser.OcrLine>,
        overlayBounds: List<ScreenBounds>,
    ): List<MoveSjParser.OcrLine> {
        val valid = overlayBounds.filter { it.isValid }
        if (valid.isEmpty()) return lines
        return lines.filterNot { line ->
            val centerX = (line.left + line.right) / 2
            val centerY = (line.top + line.bottom) / 2
            valid.any { it.containsCenter(centerX, centerY) }
        }
    }
}
