import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';

enum TransactionFormKind {
  expense(AppIcons.arrowUp, 'Nova saída'),
  income(AppIcons.arrowDown, 'Nova entrada'),
  purchase(AppIcons.creditCard, 'Nova compra');

  const TransactionFormKind(this.icon, this.title);

  final IconData icon;
  final String title;

  AppColorTokens _tokens(ColorScheme colors) =>
      colors.brightness == Brightness.dark
      ? AppColorTokens.dark
      : AppColorTokens.light;

  Color accent(ColorScheme colors) {
    final tokens = _tokens(colors);
    return switch (this) {
      expense => tokens.negative,
      income => tokens.positive,
      purchase => tokens.purple,
    };
  }

  Color container(ColorScheme colors) {
    final tokens = _tokens(colors);
    return switch (this) {
      expense => tokens.negativeSoft,
      income => tokens.positiveSoft,
      purchase => tokens.purpleSoft,
    };
  }
}

/// Reutiliza o tema global sem sobrescrever a paleta com cores locais.
ThemeData transactionFormTheme(BuildContext context) => Theme.of(context);

extension TransactionFormColors on ColorScheme {
  AppColorTokens get _tokens => brightness == Brightness.dark
      ? AppColorTokens.dark
      : AppColorTokens.light;

  Color get formFieldSurface => _tokens.surfaceSubtle;
  Color get formSheetSurface => _tokens.surface;
  Color get formBackdrop => _tokens.scrim;
}

const TextStyle transactionFormTitle = TextStyle(
  fontFamily: 'Inter',
  fontSize: 24,
  height: 30 / 24,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.35,
);
const TextStyle transactionFormLabel = TextStyle(
  fontFamily: 'Inter',
  fontSize: 12,
  height: 16 / 12,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.1,
);
const TextStyle transactionFormCaption = TextStyle(
  fontFamily: 'Inter',
  fontSize: 12,
  height: 16 / 12,
);
