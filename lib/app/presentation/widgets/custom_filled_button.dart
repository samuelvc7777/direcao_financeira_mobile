import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class CustomFilledButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? backgroundColor;
  final IconData? icon;

  const CustomFilledButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final effectiveBackground = backgroundColor ?? colors.primary;
    final effectiveForeground = backgroundColor == null
        ? colors.onPrimary
        : colors.contrastOn(effectiveBackground);

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: effectiveBackground,
          foregroundColor: effectiveForeground,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md + 2,
            horizontal: AppSpacing.lg,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          elevation: 0,
          disabledBackgroundColor: colors.surfaceMuted,
          disabledForegroundColor: colors.textTertiary,
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colors.textTertiary,
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    AppIcon(
                      icon!,
                      size: AppIconSize.md,
                      color: effectiveForeground,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    text,
                    style: textTheme.titleMedium?.copyWith(
                      color: onPressed == null
                          ? colors.textTertiary
                          : effectiveForeground,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
