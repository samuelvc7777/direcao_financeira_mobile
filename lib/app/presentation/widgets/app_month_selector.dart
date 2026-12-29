import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class AppMonthSelector extends StatelessWidget {
  const AppMonthSelector({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          IconButton(
            icon: AppIcon(
              AppIcons.chevronLeft,
              color: colors.textPrimary,
              size: AppIconSize.md,
            ),
            onPressed: onPrevious,
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: textTheme.labelLarge,
              ),
            ),
          ),
          IconButton(
            icon: AppIcon(
              AppIcons.chevronRight,
              color: colors.textPrimary,
              size: AppIconSize.md,
            ),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
