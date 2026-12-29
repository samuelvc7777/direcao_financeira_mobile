import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../settings_controller.dart';

class SettingsSectionCard extends StatelessWidget {
  const SettingsSectionCard({
    super.key,
    required this.title,
    required this.items,
    required this.onItemTap,
  });

  final String title;
  final List<SettingsItemData> items;
  final ValueChanged<SettingsItemData> onItemTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            children: List.generate(
              items.length,
              (index) => _SettingsItemTile(
                item: items[index],
                isFirst: index == 0,
                isLast: index == items.length - 1,
                onTap: () => onItemTap(items[index]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsItemTile extends StatelessWidget {
  const _SettingsItemTile({
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final SettingsItemData item;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return InkWell(
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
        bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
      ),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _IconBadge(icon: item.icon),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      if (item.footnote != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.footnote!,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppIcon(
                  AppIcons.chevronRight,
                  color: colors.textSecondary,
                  size: AppIconSize.md,
                ),
              ],
            ),
            if (!isLast) ...[
              const SizedBox(height: 16),
              Divider(color: colors.borderSubtle, height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
      ),
      child: Center(
        child: AppIcon(icon, color: colors.textPrimary, size: AppIconSize.lg),
      ),
    );
  }
}
