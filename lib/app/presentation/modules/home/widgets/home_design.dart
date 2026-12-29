import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Adaptador fino de layout da Home sobre os tokens globais (`context.colors`).
class HomeDesign {
  HomeDesign(BuildContext context)
    : colors = context.colors,
      textTheme = Theme.of(context).extension<AppColorTokens>() != null
          ? context.appTextTheme
          : AppTypography.buildTextTheme(context.colors),
      dark = context.colors.isDark;

  final AppColorTokens colors;
  final TextTheme textTheme;
  final bool dark;

  static const blue = AppPalette.blueLight;
  static const cyan = AppPalette.tealLight;
  static const violet = AppPalette.purpleLight;
  static const green = AppPalette.greenLight;
  static const rose = AppPalette.redLight;
  static const amber = AppPalette.amberBright;

  Color get background => colors.background;
  Color get surface => colors.surface;
  Color get low => colors.surfaceSubtle;
  Color get container => colors.surfaceMuted;
  Color get high => colors.surfaceSelected;
  Color get ink => colors.textPrimary;
  Color get muted => colors.textSecondary;
  Color get outline => colors.borderSubtle;
  Color get primary => colors.primary;
  Color get purple => colors.purpleSoft;
  Color get onPurple => colors.onPurpleSoft;
  Color get goal => colors.warningSoft;
  Color get onGoal => colors.onWarningSoft;
  Color get income => colors.positiveSoft;
  Color get onIncome => colors.onPositiveSoft;
  Color get error => colors.negativeSoft;
  Color get onError => colors.onNegativeSoft;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  String money(num value, bool visible) =>
      visible ? _currency.format(value) : 'R\$ •••••';

  TextStyle style(
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double spacing = 0,
  }) => (textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color ?? ink,
    letterSpacing: spacing,
  );

  TextStyle get body =>
      textTheme.bodySmall?.copyWith(color: muted) ?? style(12, 16, color: muted);
  TextStyle get label =>
      textTheme.labelMedium?.copyWith(color: ink) ??
      style(12, 16, weight: FontWeight.w600);
  TextStyle get labelLarge =>
      textTheme.labelLarge?.copyWith(color: ink) ??
      style(14, 18, weight: FontWeight.w600);
  TextStyle get title =>
      textTheme.titleMedium?.copyWith(color: ink) ??
      style(16, 22, weight: FontWeight.w600);
  TextStyle get heading =>
      textTheme.headlineSmall?.copyWith(color: ink) ??
      style(18, 24, weight: FontWeight.w700);
  TextStyle get headline =>
      textTheme.headlineLarge?.copyWith(color: ink) ??
      style(24, 30, weight: FontWeight.w700);
  TextStyle get badge =>
      textTheme.labelSmall?.copyWith(color: ink) ??
      style(11, 14, weight: FontWeight.w600);

  BoxDecoration panel({
    double radius = AppRadius.md,
    Color? color,
    Color? border,
    bool outlined = true,
    bool shadow = false,
  }) => BoxDecoration(
    color: color ?? surface,
    borderRadius: AppRadius.custom(radius),
    border: outlined ? Border.all(color: border ?? outline) : null,
  );
}

Widget homeIcon(
  IconData icon,
  Color fill,
  Color ink, {
  double size = 40,
  double iconSize = AppIconSize.md,
  double? radius,
}) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    color: fill,
    borderRadius: AppRadius.custom(radius ?? AppRadius.sm),
  ),
  alignment: Alignment.center,
  child: AppIcon(icon, color: ink, size: iconSize),
);

class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading(
    this.title, {
    super.key,
    this.dot,
    required this.onPressed,
    this.action = 'Gerenciar',
  });

  final String title;
  final Color? dot;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Row(
      children: [
        if (dot case final color?) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(child: Text(title, style: design.heading)),
        const SizedBox(width: AppSpacing.sm),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: design.colors.accentInfo,
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              Text(
                action,
                style: design.label.copyWith(color: design.colors.accentInfo),
              ),
              AppIcon(
                AppIcons.chevronRight,
                size: AppIconSize.sm,
                color: design.colors.accentInfo,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget homeTotal(HomeDesign design, String title, String value) => Container(
  padding: const EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.sm,
  ),
  decoration: design.panel(
    radius: AppRadius.sm,
    color: design.low,
    outlined: false,
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(title, style: design.body)),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(value, textAlign: TextAlign.end, style: design.labelLarge),
      ),
    ],
  ),
);

Widget homeEmpty(
  HomeDesign design,
  String message,
  IconData icon,
  Color iconFill,
  Color iconColor, {
  String? title,
}) => Container(
  width: double.infinity,
  padding: AppSpacing.cardInsets,
  decoration: design.panel(radius: AppRadius.md, color: design.low),
  child: Row(
    spacing: AppSpacing.md,
    children: [
      homeIcon(icon, iconFill, iconColor),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) Text(title, style: design.label),
            Text(message, style: design.body),
          ],
        ),
      ),
    ],
  ),
);

Widget homeSegments(
  HomeDesign design,
  List<String> labels,
  int selected,
  ValueChanged<int>? onChanged, {
  double height = 36,
}) => Container(
  padding: const EdgeInsets.all(AppSpacing.xs),
  decoration: design.panel(
    radius: AppRadius.sm,
    color: design.container,
    outlined: false,
  ),
  child: Row(
    spacing: AppSpacing.xs,
    children: [
      for (var index = 0; index < labels.length; index++)
        Expanded(
          child: Semantics(
            selected: index == selected,
            child: DecoratedBox(
              decoration: design.panel(
                radius: AppRadius.sm,
                color: index == selected
                    ? design.surface
                    : design.colors.transparent,
                outlined: index == selected && !design.dark,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: onChanged == null ? null : () => onChanged(index),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: height),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Text(
                          labels[index],
                          textAlign: TextAlign.center,
                          style: design.label.copyWith(
                            color: index == selected
                                ? design.ink
                                : design.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  ),
);
