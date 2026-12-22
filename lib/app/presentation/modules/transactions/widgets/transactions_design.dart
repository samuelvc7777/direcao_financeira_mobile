import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class TransactionsDesign {
  TransactionsDesign(BuildContext context)
    : colors = Theme.of(context).colorScheme;

  final ColorScheme colors;

  bool get dark => colors.brightness == Brightness.dark;
  Color get ink => colors.onSurface;
  Color get muted => colors.onSurfaceVariant;
  Color get surface => colors.surface;
  Color get low => colors.surfaceContainerHigh;
  Color get neutral => colors.surfaceContainerHighest;
  Color get outline => colors.outlineVariant;
  Color get primary => colors.primary;
  Color get income => AppColors.emerald;
  Color get incomeFill => income.withValues(alpha: 0.12);
  Color get expense => AppColors.rose;
  Color get expenseFill => expense.withValues(alpha: 0.12);
  Color get warningFill => AppColors.amber.withValues(alpha: 0.12);
  Color get onWarningFill => dark ? AppColors.amber : ink;
  Color get error => colors.error;
  Color get onError => colors.onError;
  Color get errorFill => colors.errorContainer;
  Color get onErrorFill => colors.onErrorContainer;
  Color get backdrop => Colors.black54;

  TextStyle text(
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w600,
    Color? color,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color ?? ink,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get headline => text(20, 26, weight: FontWeight.w700);
  TextStyle get heading => text(18, 24);
  TextStyle get title => text(14, 20);
  TextStyle get label => text(12, 16, color: muted);
  TextStyle get body => text(12, 16, weight: FontWeight.w400, color: muted);

  BoxDecoration panel({double radius = 16, Color? color}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: outline),
  );

  Widget icon(
    IconData icon,
    Color fill,
    Color foreground, {
    double size = 40,
    double iconSize = 20,
    double radius = 12,
  }) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Icon(icon, size: iconSize, color: foreground),
  );
}
