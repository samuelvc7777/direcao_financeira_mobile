import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_color_tokens.dart';
import '../theme/app_icons.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

enum AppSnackbarTone { neutral, success, error, warning, info }

class AppSnackbar {
  static const Duration defaultDuration = Duration(milliseconds: 900);

  static AppColorTokens _tokens() {
    final theme = Get.theme;
    return theme.extension<AppColorTokens>() ??
        (theme.brightness == Brightness.dark
            ? AppColorTokens.dark
            : AppColorTokens.light);
  }

  static SnackbarController success(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = defaultDuration,
  }) => show(
    title,
    message,
    tone: AppSnackbarTone.success,
    snackPosition: snackPosition,
    duration: duration,
  );

  static SnackbarController error(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = const Duration(milliseconds: 2400),
  }) => show(
    title,
    message,
    tone: AppSnackbarTone.error,
    snackPosition: snackPosition,
    duration: duration,
  );

  static SnackbarController warning(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = defaultDuration,
  }) => show(
    title,
    message,
    tone: AppSnackbarTone.warning,
    snackPosition: snackPosition,
    duration: duration,
  );

  static SnackbarController info(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = defaultDuration,
  }) => show(
    title,
    message,
    tone: AppSnackbarTone.info,
    snackPosition: snackPosition,
    duration: duration,
  );

  static SnackbarController show(
    String title,
    String message, {
    AppSnackbarTone tone = AppSnackbarTone.neutral,
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Color? backgroundColor,
    Color? colorText,
    Duration duration = defaultDuration,
    Widget? icon,
    EdgeInsets? margin,
    double? borderRadius,
    bool isDismissible = true,
  }) {
    final tokens = _tokens();
    final (Color bg, Color fg, IconData? defaultIcon) = switch (tone) {
      AppSnackbarTone.success => (
        tokens.positive,
        tokens.onPositive,
        AppIcons.checkCircle,
      ),
      AppSnackbarTone.error => (
        tokens.negative,
        tokens.onNegative,
        AppIcons.error,
      ),
      AppSnackbarTone.warning => (
        tokens.warning,
        tokens.onWarning,
        AppIcons.warning,
      ),
      AppSnackbarTone.info => (
        tokens.accentInfo,
        tokens.onMedia,
        AppIcons.info,
      ),
      AppSnackbarTone.neutral => (
        tokens.inverseSurface,
        tokens.onInverseSurface,
        null,
      ),
    };

    final resolvedBackground = backgroundColor == null
        ? bg
        : Color.alphaBlend(backgroundColor, tokens.surface);
    final resolvedText = colorText ??
        (backgroundColor == null ? fg : tokens.contrastOn(resolvedBackground));
    final resolvedIcon =
        icon ??
        (defaultIcon == null
            ? null
            : AppIcon(defaultIcon, color: resolvedText, size: AppIconSize.md));

    return Get.snackbar(
      title,
      message,
      snackPosition: snackPosition,
      backgroundColor: resolvedBackground,
      colorText: resolvedText,
      duration: duration,
      icon: resolvedIcon,
      margin: margin ?? const EdgeInsets.all(AppSpacing.lg),
      borderRadius: borderRadius ?? AppRadius.sm,
      isDismissible: isDismissible,
    );
  }
}
