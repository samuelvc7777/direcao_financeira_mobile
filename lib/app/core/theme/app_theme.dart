import 'package:flutter/material.dart';

import 'app_color_tokens.dart';
import 'app_icons.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Tema global estilo Uber Base (Material 3, contraste monocromático, flat).
class AppTheme {
  static ThemeData get light => _build(AppColorTokens.light);
  static ThemeData get dark => _build(AppColorTokens.dark);

  static ThemeData _build(AppColorTokens tokens) {
    final textTheme = AppTypography.buildTextTheme(tokens);
    final colorScheme = ColorScheme(
      brightness: tokens.brightness,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      primaryContainer: tokens.surfaceMuted,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.accentInfo,
      onSecondary: tokens.onMedia,
      secondaryContainer: tokens.accentInfoSoft,
      onSecondaryContainer: tokens.accentInfo,
      tertiary: tokens.purple,
      onTertiary: tokens.contrastOn(tokens.purple),
      tertiaryContainer: tokens.purpleSoft,
      onTertiaryContainer: tokens.onPurpleSoft,
      error: tokens.negative,
      onError: tokens.onNegative,
      errorContainer: tokens.negativeSoft,
      onErrorContainer: tokens.onNegativeSoft,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      onSurfaceVariant: tokens.textSecondary,
      surfaceContainerLowest: tokens.background,
      surfaceContainerLow: tokens.surfaceSubtle,
      surfaceContainer: tokens.surfaceSubtle,
      surfaceContainerHigh: tokens.surfaceMuted,
      surfaceContainerHighest: tokens.surfaceSelected,
      outline: tokens.borderStrong,
      outlineVariant: tokens.borderSubtle,
      shadow: tokens.shadowOverlay,
      scrim: tokens.scrim,
      inverseSurface: tokens.inverseSurface,
      onInverseSurface: tokens.onInverseSurface,
      inversePrimary: tokens.onPrimary,
    );

    final buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.smAll);
    final inputBorderNone = OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: BorderSide(color: tokens.transparent, width: 1.5),
    );
    final inputBorderFocused = OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: BorderSide(color: tokens.borderStrong, width: 1.5),
    );
    final inputBorderError = OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: BorderSide(color: tokens.negative, width: 1.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: tokens.brightness,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      extensions: [tokens],
      textTheme: textTheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      splashColor: tokens.textPrimary.withValues(alpha: 0.06),
      highlightColor: tokens.textPrimary.withValues(alpha: 0.04),
      iconTheme: IconThemeData(
        color: tokens.textPrimary,
        size: AppIconSize.lg,
        fill: 1,
        weight: 500,
        grade: 0,
        opticalSize: AppIconSize.lg,
      ),
      primaryIconTheme: IconThemeData(
        color: tokens.onPrimary,
        size: AppIconSize.lg,
        fill: 1,
        weight: 500,
        grade: 0,
        opticalSize: AppIconSize.lg,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: tokens.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: IconThemeData(
          color: tokens.textPrimary,
          size: AppIconSize.lg,
          fill: 1,
          weight: 500,
          opticalSize: AppIconSize.lg,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          disabledBackgroundColor: tokens.surfaceMuted,
          disabledForegroundColor: tokens.textTertiary,
          elevation: 0,
          shadowColor: tokens.transparent,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md + 2,
            horizontal: AppSpacing.xl,
          ),
          shape: buttonShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          disabledBackgroundColor: tokens.surfaceMuted,
          disabledForegroundColor: tokens.textTertiary,
          elevation: 0,
          shadowColor: tokens.transparent,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md + 2,
            horizontal: AppSpacing.xl,
          ),
          shape: buttonShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          disabledForegroundColor: tokens.textTertiary,
          side: BorderSide(color: tokens.borderSubtle, width: 1.5),
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md + 2,
            horizontal: AppSpacing.xl,
          ),
          shape: buttonShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.accentInfo,
          disabledForegroundColor: tokens.textTertiary,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          disabledForegroundColor: tokens.textTertiary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: tokens.textTertiary),
        labelStyle: textTheme.labelLarge?.copyWith(color: tokens.textSecondary),
        errorStyle: textTheme.bodySmall?.copyWith(color: tokens.negative),
        border: inputBorderNone,
        enabledBorder: inputBorderNone,
        disabledBorder: inputBorderNone,
        focusedBorder: inputBorderFocused,
        errorBorder: inputBorderError,
        focusedErrorBorder: inputBorderError,
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceSubtle,
        surfaceTintColor: tokens.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: tokens.borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: tokens.transparent,
        modalBackgroundColor: tokens.surface,
        modalBarrierColor: tokens.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
        dragHandleColor: tokens.borderSubtle,
        dragHandleSize: const Size(36, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: tokens.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.textSecondary,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceMuted,
        selectedColor: tokens.primary,
        disabledColor: tokens.surfaceSubtle,
        side: BorderSide.none,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        labelStyle: textTheme.labelMedium!,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: tokens.onPrimary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.onPrimary;
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.primary;
          return tokens.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.transparent;
          return tokens.borderSubtle;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.primary;
          return tokens.transparent;
        }),
        checkColor: WidgetStatePropertyAll(tokens.onPrimary),
        side: BorderSide(color: tokens.textSecondary, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xsAll),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.primary;
          return tokens.textSecondary;
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.textPrimary,
        textColor: tokens.textPrimary,
        contentPadding: AppSpacing.listTileInsets,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.primary,
        foregroundColor: tokens.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.primary,
        linearTrackColor: tokens.surfaceMuted,
        circularTrackColor: tokens.surfaceMuted,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: tokens.accentInfo,
        unselectedLabelColor: tokens.textSecondary,
        indicatorColor: tokens.primary,
        dividerColor: tokens.borderSubtle,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.primary,
        selectionColor: tokens.accentInfo.withValues(alpha: 0.25),
        selectionHandleColor: tokens.primary,
      ),
    );
  }
}
