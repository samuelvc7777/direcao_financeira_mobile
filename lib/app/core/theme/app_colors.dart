import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Camada de compatibilidade durante a migração para `context.colors`.
///
/// Prefira `context.colors` (`AppColorTokens`) em widgets e `AppSnackbar.*`
/// em controllers.
class AppColors {
  // Brand / Neutros
  static const Color deepNavy = AppPalette.black;
  static const Color midnight = AppPalette.dark950;
  static const Color royalBlue = AppPalette.blueLight;
  static const Color electricCyan = AppPalette.tealLight;
  static const Color violet = AppPalette.purpleLight;
  static const Color emerald = AppPalette.greenLight;
  static const Color rose = AppPalette.redLight;
  static const Color amber = AppPalette.amberBright;
  static const Color sky = AppPalette.blueLight;
  static const Color gold = AppPalette.amberBright;
  static const Color lime = AppPalette.greenDark;

  // Primary & Brand Mapping
  static const Color primary = AppPalette.blueLight;
  static const Color secondary = AppPalette.blueLight;
  static const Color accent = AppPalette.amberBright;

  // Neutral / Backgrounds
  static const Color background = AppPalette.white;
  static const Color backgroundDark = AppPalette.black;
  static const Color surface = AppPalette.white;
  static const Color surfaceDark = AppPalette.dark950;

  // Semantic
  static const Color success = AppPalette.greenLight;
  static const Color error = AppPalette.redLight;
  static const Color warning = AppPalette.amberBright;
  static const Color info = AppPalette.blueLight;

  // Accent do App por Seção
  static const Color accountsAccent = AppPalette.tealLight;
  static const Color cardsAccent = AppPalette.purpleLight;
  static const Color goalsAccent = AppPalette.amberBright;

  // Text
  static const Color textPrimary = AppPalette.black;
  static const Color textSecondary = AppPalette.gray600;
  static const Color textLight = AppPalette.gray500;

  // Dark Mode Text
  static const Color textPrimaryDark = AppPalette.white;
  static const Color textSecondaryDark = AppPalette.darkTextSecondary;

  // Aliases legados
  static const Color petrol = AppPalette.black;
  static const Color teal = AppPalette.black;
  static const Color aqua = AppPalette.tealLight;
  static const Color sand = AppPalette.amberBright;
  static const Color rust = AppPalette.redLight;
}
