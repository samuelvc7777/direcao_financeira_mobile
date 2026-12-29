import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool isPassword;
  final bool obscureText;
  final VoidCallback? onTogglePassword;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final Widget? suffixIcon;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final void Function(String)? onChanged;
  final bool compact;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.isPassword = false,
    this.obscureText = false,
    this.onTogglePassword,
    this.keyboardType,
    this.validator,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    this.suffixIcon,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final labelSpacing = compact ? AppSpacing.xs + 2 : AppSpacing.sm;
    final contentPadding = compact
        ? const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          )
        : const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.md + 2,
          );
    final iconSize = compact ? AppIconSize.md : AppIconSize.lg - 2;
    final iconConstraints = compact
        ? const BoxConstraints(minWidth: 42, minHeight: 42)
        : const BoxConstraints(minWidth: 48, minHeight: 48);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: (compact ? textTheme.labelMedium : textTheme.labelLarge)
              ?.copyWith(color: colors.textPrimary),
        ),
        SizedBox(height: labelSpacing),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
          inputFormatters: inputFormatters,
          textAlign: textAlign,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          onChanged: onChanged,
          style: textTheme.bodyLarge?.copyWith(color: colors.textPrimary),
          decoration: InputDecoration(
            isDense: compact,
            contentPadding: contentPadding,
            hintText: hint,
            hintStyle: textTheme.bodyLarge?.copyWith(
              color: colors.textTertiary,
            ),
            prefixIcon: AppIcon(
              icon,
              color: colors.textSecondary,
              size: iconSize,
            ),
            prefixIconConstraints: iconConstraints,
            suffixIcon: isPassword
                ? IconButton(
                    icon: AppIcon(
                      obscureText ? AppIcons.visibilityOff : AppIcons.visibility,
                      color: colors.textSecondary,
                      size: AppIconSize.md,
                    ),
                    onPressed: onTogglePassword,
                  )
                : suffixIcon,
            filled: true,
            fillColor: colors.surfaceSubtle,
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.smAll,
              borderSide: BorderSide(color: colors.transparent, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.smAll,
              borderSide: BorderSide(color: colors.borderStrong, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.smAll,
              borderSide: BorderSide(color: colors.negative, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppRadius.smAll,
              borderSide: BorderSide(color: colors.negative, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
