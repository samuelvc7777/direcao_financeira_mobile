import 'package:flutter/material.dart';

import 'app_color_tokens.dart';

/// Escala tipográfica oficial usando `Inter` empacotada localmente (pesos 400–800).
abstract final class AppTypography {
  static const String fontFamily = 'Inter';
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle _base({
    required double size,
    required double lineHeight,
    required FontWeight weight,
    required Color color,
    double letterSpacing = 0,
    bool useTabular = false,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: useTabular ? tabular : null,
    );
  }

  static TextTheme buildTextTheme(AppColorTokens colors) {
    final primary = colors.textPrimary;
    final secondary = colors.textSecondary;

    return TextTheme(
      displayLarge: _base(
        size: 32,
        lineHeight: 38,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.5,
        useTabular: true,
      ),
      displayMedium: _base(
        size: 28,
        lineHeight: 34,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.4,
        useTabular: true,
      ),
      displaySmall: _base(
        size: 24,
        lineHeight: 30,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.35,
        useTabular: true,
      ),
      headlineLarge: _base(
        size: 24,
        lineHeight: 30,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.35,
        useTabular: true,
      ),
      headlineMedium: _base(
        size: 20,
        lineHeight: 26,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.25,
        useTabular: true,
      ),
      headlineSmall: _base(
        size: 18,
        lineHeight: 24,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.2,
        useTabular: true,
      ),
      titleLarge: _base(
        size: 18,
        lineHeight: 24,
        weight: FontWeight.w700,
        color: primary,
        letterSpacing: -0.15,
        useTabular: true,
      ),
      titleMedium: _base(
        size: 16,
        lineHeight: 22,
        weight: FontWeight.w600,
        color: primary,
        letterSpacing: -0.1,
        useTabular: true,
      ),
      titleSmall: _base(
        size: 14,
        lineHeight: 20,
        weight: FontWeight.w600,
        color: primary,
        useTabular: true,
      ),
      bodyLarge: _base(
        size: 16,
        lineHeight: 22,
        weight: FontWeight.w400,
        color: primary,
      ),
      bodyMedium: _base(
        size: 14,
        lineHeight: 20,
        weight: FontWeight.w400,
        color: primary,
      ),
      bodySmall: _base(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w400,
        color: secondary,
      ),
      labelLarge: _base(
        size: 14,
        lineHeight: 18,
        weight: FontWeight.w600,
        color: primary,
        useTabular: true,
      ),
      labelMedium: _base(
        size: 12,
        lineHeight: 16,
        weight: FontWeight.w600,
        color: primary,
        letterSpacing: 0.1,
        useTabular: true,
      ),
      labelSmall: _base(
        size: 11,
        lineHeight: 14,
        weight: FontWeight.w600,
        color: secondary,
        letterSpacing: 0.2,
        useTabular: true,
      ),
    );
  }
}
