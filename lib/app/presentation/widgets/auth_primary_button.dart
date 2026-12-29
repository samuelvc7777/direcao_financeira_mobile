import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_radius.dart';

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isLoading,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final enabled = !isLoading && onPressed != null;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.surfaceMuted,
          disabledForegroundColor: colors.textTertiary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          elevation: 0,
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  color: colors.textTertiary,
                  strokeWidth: 2,
                ),
              )
            : Text(
                label,
                style: textTheme.titleMedium?.copyWith(
                  color: enabled ? colors.onPrimary : colors.textTertiary,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
