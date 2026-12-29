import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.height = 64,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.onTogglePassword,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final double height;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final VoidCallback? onTogglePassword;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_refreshBorder);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_refreshBorder)
      ..dispose();
    super.dispose();
  }

  void _refreshBorder() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final hasFocus = _focusNode.hasFocus;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focusNode.requestFocus,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.standard,
        height: widget.height,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: hasFocus ? colors.borderStrong : colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            AppIcon(
              widget.icon,
              color: hasFocus ? colors.accentInfo : colors.textSecondary,
              size: AppIconSize.md,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    maxLines: 1,
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      obscureText: widget.obscureText,
                      keyboardType: widget.keyboardType,
                      textCapitalization: widget.textCapitalization,
                      textInputAction: widget.textInputAction,
                      inputFormatters: widget.inputFormatters,
                      onSubmitted: widget.onSubmitted,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        height: 1.15,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: widget.hint,
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          color: colors.textTertiary,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.onTogglePassword != null) ...[
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                onPressed: widget.onTogglePassword,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 40,
                ),
                icon: AppIcon(
                  widget.obscureText
                      ? AppIcons.visibility
                      : AppIcons.visibilityOff,
                  color: colors.textSecondary,
                  size: AppIconSize.md,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
