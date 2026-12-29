import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';

class TransactionsDesign {
  TransactionsDesign(BuildContext context)
    : tokens = context.colors,
      textTheme = Theme.of(context).extension<AppColorTokens>() != null
          ? context.appTextTheme
          : AppTypography.buildTextTheme(context.colors);

  final AppColorTokens tokens;
  final TextTheme textTheme;

  bool get dark => tokens.isDark;
  Color get ink => tokens.textPrimary;
  Color get muted => tokens.textSecondary;
  Color get surface => tokens.surface;
  Color get low => tokens.surfaceSubtle;
  Color get neutral => tokens.surfaceMuted;
  Color get outline => tokens.borderSubtle;
  Color get primary => tokens.primary;
  Color get income => tokens.positive;
  Color get incomeFill => tokens.positiveSoft;
  Color get expense => tokens.negative;
  Color get expenseFill => tokens.negativeSoft;
  Color get warningFill => tokens.warningSoft;
  Color get onWarningFill => tokens.onWarningSoft;
  Color get error => tokens.negative;
  Color get onError => tokens.onNegative;
  Color get errorFill => tokens.negativeSoft;
  Color get onErrorFill => tokens.onNegativeSoft;
  Color get backdrop => tokens.scrim;

  TextStyle text(
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w600,
    Color? color,
  }) => (textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color ?? ink,
  );

  TextStyle get headline => textTheme.headlineMedium ?? text(20, 26, weight: FontWeight.w700);
  TextStyle get heading => textTheme.headlineSmall ?? text(18, 24);
  TextStyle get title => textTheme.titleSmall ?? text(14, 20);
  TextStyle get label => textTheme.labelMedium?.copyWith(color: muted) ?? text(12, 16, color: muted);
  TextStyle get body => textTheme.bodySmall?.copyWith(color: muted) ?? text(12, 16, weight: FontWeight.w400, color: muted);

  BoxDecoration panel({double radius = AppRadius.md, Color? color}) =>
      BoxDecoration(
        color: color ?? surface,
        borderRadius: AppRadius.custom(radius),
        border: Border.all(color: outline),
      );

  Widget icon(
    IconData icon,
    Color fill,
    Color foreground, {
    double size = 40,
    double iconSize = AppIconSize.md,
    double radius = AppRadius.sm,
  }) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: fill,
      borderRadius: AppRadius.custom(radius),
    ),
    child: AppIcon(icon, size: iconSize, color: foreground),
  );
}
