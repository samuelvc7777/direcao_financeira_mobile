import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import 'onboarding_press_scale.dart';

class OnboardingAreaCard extends StatelessWidget {
  const OnboardingAreaCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.softBackgroundColor,
    required this.onTap,
    this.enabled = true,
    this.reduceMotion = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color softBackgroundColor;
  final VoidCallback onTap;
  final bool enabled;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Semantics(
      button: true,
      enabled: enabled,
      label: title,
      hint: subtitle,
      child: OnboardingPressScale(
        enabled: enabled,
        reduceMotion: reduceMotion,
        child: Material(
          color: colors.isDark ? colors.surfaceSubtle : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: colors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 86),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: softBackgroundColor,
                        borderRadius: AppRadius.custom(14),
                      ),
                      child: Center(
                        child: AppIcon(
                          icon,
                          size: AppIconSize.lg,
                          color: accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            subtitle,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppIcon(
                      AppIcons.chevronRight,
                      size: AppIconSize.md,
                      color: colors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
