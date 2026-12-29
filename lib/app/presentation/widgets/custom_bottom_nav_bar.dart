import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final items = const [
      (icon: AppIcons.home, label: 'Início', compactLabel: 'Início'),
      (
        icon: AppIcons.transactions,
        label: 'Transações',
        compactLabel: 'Finanças',
      ),
      (icon: AppIcons.journey, label: 'Jornada', compactLabel: 'Jornada'),
      (icon: AppIcons.settings, label: 'Ajustes', compactLabel: 'Ajustes'),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final isCompact = constraints.maxWidth < 360 || textScale > 1.1;

            return SizedBox(
              height: isCompact ? 62 : 64,
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++)
                    Expanded(
                      child: _NavItem(
                        icon: items[index].icon,
                        label: isCompact
                            ? items[index].compactLabel
                            : items[index].label,
                        selected: index == currentIndex,
                        onTap: () => onTap(index),
                        colors: colors,
                        textTheme: textTheme,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.colors,
    required this.textTheme,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final color = selected ? colors.accentInfo : colors.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              width: selected ? 28 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? colors.accentInfo : colors.transparent,
                borderRadius: AppRadius.pillAll,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs + 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(
                      icon,
                      size: AppIconSize.lg,
                      color: color,
                      filled: selected,
                      weight: selected ? 600 : 400,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
