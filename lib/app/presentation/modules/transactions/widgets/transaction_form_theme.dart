import 'package:flutter/material.dart';

enum TransactionFormKind {
  expense(Icons.arrow_upward, 'Nova saída'),
  income(Icons.arrow_downward, 'Nova entrada'),
  purchase(Icons.credit_card, 'Nova compra');

  const TransactionFormKind(this.icon, this.title);

  final IconData icon;
  final String title;

  Color accent(ColorScheme colors) => switch (this) {
    expense => colors.error,
    income =>
      colors.brightness == Brightness.dark
          ? const Color(0xFF4EDEA3)
          : const Color(0xFF006C49),
    purchase => colors.tertiary,
  };

  Color container(ColorScheme colors) => switch (this) {
    expense => colors.errorContainer,
    income =>
      colors.brightness == Brightness.dark
          ? const Color(0xFF005236)
          : const Color(0xFFBEFFDB),
    purchase => colors.tertiaryContainer,
  };
}

ThemeData transactionFormTheme(BuildContext context) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  Color pair(int light, int night) => Color(dark ? night : light);

  final colors = theme.colorScheme.copyWith(
    surface: pair(0xFFF8F9FC, 0xFF12131A),
    onSurface: pair(0xFF1A1B22, 0xFFE3E1EB),
    onSurfaceVariant: pair(0xFF444653, 0xFFC4C5D5),
    surfaceContainerLowest: pair(0xFFFFFFFF, 0xFF0D0E14),
    surfaceContainerLow: pair(0xFFF4F2FC, 0xFF1A1B22),
    surfaceContainer: pair(0xFFEEEDF7, 0xFF1E1F26),
    surfaceContainerHigh: pair(0xFFE8E7F1, 0xFF282A31),
    surfaceContainerHighest: pair(0xFFE3E1EB, 0xFF33343C),
    outline: pair(0xFF757684, 0xFF8E909F),
    outlineVariant: pair(0xFFC4C5D5, 0xFF444653),
    primary: pair(0xFF1E40AF, 0xFFB8C4FF),
    onPrimary: pair(0xFFFFFFFF, 0xFF002584),
    primaryContainer: pair(0xFFDDE1FF, 0xFF1E40AF),
    secondary: pair(0xFF00687A, 0xFF4CD7F6),
    tertiary: pair(0xFF5516BE, 0xFFD0BCFF),
    tertiaryContainer: pair(0xFFE9DDFF, 0xFF5516BE),
    error: pair(0xFFBC0B3B, 0xFFFFB2B7),
    errorContainer: pair(0xFFFFDADB, 0xFF92002A),
  );

  return theme.copyWith(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    textTheme: theme.textTheme.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    ),
  );
}

extension TransactionFormColors on ColorScheme {
  Color get formFieldSurface =>
      brightness == Brightness.dark ? surfaceContainer : surfaceContainerLowest;

  Color get formSheetSurface => brightness == Brightness.dark
      ? surfaceContainerHigh
      : surfaceContainerLowest;

  Color get formBackdrop => brightness == Brightness.dark
      ? surfaceContainerLowest.withValues(alpha: .75)
      : const Color(0x802F3037);
}

const transactionFormTitle = TextStyle(
  fontSize: 24,
  height: 30 / 24,
  fontWeight: FontWeight.w700,
  letterSpacing: -.25,
);
const transactionFormLabel = TextStyle(
  fontSize: 12,
  height: 16 / 12,
  fontWeight: FontWeight.w600,
  letterSpacing: .2,
);
const transactionFormCaption = TextStyle(
  fontSize: 12,
  height: 16 / 12,
  letterSpacing: .1,
);
