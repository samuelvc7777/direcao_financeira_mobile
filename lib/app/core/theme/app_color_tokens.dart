import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Tokens semânticos de cor acessíveis via `context.colors`.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceMuted,
    required this.surfaceSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.onInverseMuted,
    required this.onInverseDivider,
    required this.onInverseChip,
    required this.accentInfo,
    required this.accentInfoSoft,
    required this.positive,
    required this.positiveSoft,
    required this.onPositive,
    required this.onPositiveSoft,
    required this.negative,
    required this.negativeSoft,
    required this.onNegative,
    required this.onNegativeSoft,
    required this.warning,
    required this.warningSoft,
    required this.onWarning,
    required this.onWarningSoft,
    required this.purple,
    required this.purpleSoft,
    required this.onPurpleSoft,
    required this.teal,
    required this.tealSoft,
    required this.onTealSoft,
    required this.scrim,
    required this.shadowOverlay,
    required this.mediaBackground,
    required this.onMedia,
    required this.onMediaMuted,
    required this.onMediaDivider,
    required this.onMediaChip,
    required this.transparent,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceMuted;
  final Color surfaceSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primary;
  final Color onPrimary;
  final Color inverseSurface;
  final Color onInverseSurface;
  final Color onInverseMuted;
  final Color onInverseDivider;
  final Color onInverseChip;
  final Color accentInfo;
  final Color accentInfoSoft;
  final Color positive;
  final Color positiveSoft;
  final Color onPositive;
  final Color onPositiveSoft;
  final Color negative;
  final Color negativeSoft;
  final Color onNegative;
  final Color onNegativeSoft;
  final Color warning;
  final Color warningSoft;
  final Color onWarning;
  final Color onWarningSoft;
  final Color purple;
  final Color purpleSoft;
  final Color onPurpleSoft;
  final Color teal;
  final Color tealSoft;
  final Color onTealSoft;
  final Color scrim;
  final Color shadowOverlay;
  final Color mediaBackground;
  final Color onMedia;
  final Color onMediaMuted;
  final Color onMediaDivider;
  final Color onMediaChip;
  final Color transparent;

  bool get isDark => brightness == Brightness.dark;

  /// Retorna `onMedia` ou `textPrimary` de acordo com a luminância da cor de fundo.
  Color contrastOn(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? AppPalette.white
      : AppPalette.black;

  /// Converte hex de entidade do banco (`#RRGGBB` ou `RRGGBB`) com fallback seguro.
  static Color parseEntityHex(String? hex, Color fallback) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    final cleaned = hex.trim().replaceFirst('#', '');
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return fallback;
    if (cleaned.length == 6) return Color(0xFF000000 | value);
    if (cleaned.length == 8) return Color(value);
    return fallback;
  }

  static const AppColorTokens light = AppColorTokens(
    brightness: Brightness.light,
    background: AppPalette.white,
    surface: AppPalette.white,
    surfaceSubtle: AppPalette.gray50,
    surfaceMuted: AppPalette.gray100,
    surfaceSelected: AppPalette.gray200,
    borderSubtle: AppPalette.gray200,
    borderStrong: AppPalette.blueLight,
    textPrimary: AppPalette.black,
    textSecondary: AppPalette.gray600,
    textTertiary: AppPalette.gray500,
    primary: AppPalette.blueLight,
    onPrimary: AppPalette.white,
    inverseSurface: AppPalette.black,
    onInverseSurface: AppPalette.white,
    onInverseMuted: AppPalette.onMediaMuted,
    onInverseDivider: AppPalette.onMediaDivider,
    onInverseChip: AppPalette.onMediaChip,
    accentInfo: AppPalette.blueLight,
    accentInfoSoft: AppPalette.blueSoftLight,
    positive: AppPalette.greenLight,
    positiveSoft: AppPalette.greenSoftLight,
    onPositive: AppPalette.white,
    onPositiveSoft: AppPalette.greenLight,
    negative: AppPalette.redLight,
    negativeSoft: AppPalette.redSoftLight,
    onNegative: AppPalette.white,
    onNegativeSoft: AppPalette.redLight,
    warning: AppPalette.amberLight,
    warningSoft: AppPalette.amberSoftLight,
    onWarning: AppPalette.white,
    onWarningSoft: AppPalette.amberLight,
    purple: AppPalette.purpleLight,
    purpleSoft: AppPalette.purpleSoftLight,
    onPurpleSoft: AppPalette.purpleLight,
    teal: AppPalette.tealLight,
    tealSoft: AppPalette.tealSoftLight,
    onTealSoft: AppPalette.tealLight,
    scrim: AppPalette.scrimLight,
    shadowOverlay: AppPalette.shadowOverlay,
    mediaBackground: AppPalette.mediaBackground,
    onMedia: AppPalette.onMediaWhite,
    onMediaMuted: AppPalette.onMediaMuted,
    onMediaDivider: AppPalette.onMediaDivider,
    onMediaChip: AppPalette.onMediaChip,
    transparent: AppPalette.transparent,
  );

  static const AppColorTokens dark = AppColorTokens(
    brightness: Brightness.dark,
    background: AppPalette.black,
    surface: AppPalette.dark950,
    surfaceSubtle: AppPalette.dark900,
    surfaceMuted: AppPalette.dark850,
    surfaceSelected: AppPalette.dark800,
    borderSubtle: AppPalette.dark850,
    borderStrong: AppPalette.blueDark,
    textPrimary: AppPalette.white,
    textSecondary: AppPalette.darkTextSecondary,
    textTertiary: AppPalette.darkTextTertiary,
    primary: AppPalette.blueLight,
    onPrimary: AppPalette.white,
    inverseSurface: AppPalette.white,
    onInverseSurface: AppPalette.black,
    onInverseMuted: AppPalette.gray600,
    onInverseDivider: AppPalette.gray200,
    onInverseChip: AppPalette.gray100,
    accentInfo: AppPalette.blueDark,
    accentInfoSoft: AppPalette.blueSoftDark,
    positive: AppPalette.greenDark,
    positiveSoft: AppPalette.greenSoftDark,
    onPositive: AppPalette.black,
    onPositiveSoft: AppPalette.greenDark,
    negative: AppPalette.redDark,
    negativeSoft: AppPalette.redSoftDark,
    onNegative: AppPalette.black,
    onNegativeSoft: AppPalette.redDark,
    warning: AppPalette.amberBright,
    warningSoft: AppPalette.amberSoftDark,
    onWarning: AppPalette.black,
    onWarningSoft: AppPalette.amberBright,
    purple: AppPalette.purpleDark,
    purpleSoft: AppPalette.purpleSoftDark,
    onPurpleSoft: AppPalette.purpleDark,
    teal: AppPalette.tealDark,
    tealSoft: AppPalette.tealSoftDark,
    onTealSoft: AppPalette.tealDark,
    scrim: AppPalette.scrimDark,
    shadowOverlay: AppPalette.shadowOverlay,
    mediaBackground: AppPalette.mediaBackground,
    onMedia: AppPalette.onMediaWhite,
    onMediaMuted: AppPalette.onMediaMuted,
    onMediaDivider: AppPalette.onMediaDivider,
    onMediaChip: AppPalette.onMediaChip,
    transparent: AppPalette.transparent,
  );

  @override
  AppColorTokens copyWith({
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceMuted,
    Color? surfaceSelected,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    Color? inverseSurface,
    Color? onInverseSurface,
    Color? onInverseMuted,
    Color? onInverseDivider,
    Color? onInverseChip,
    Color? accentInfo,
    Color? accentInfoSoft,
    Color? positive,
    Color? positiveSoft,
    Color? onPositive,
    Color? onPositiveSoft,
    Color? negative,
    Color? negativeSoft,
    Color? onNegative,
    Color? onNegativeSoft,
    Color? warning,
    Color? warningSoft,
    Color? onWarning,
    Color? onWarningSoft,
    Color? purple,
    Color? purpleSoft,
    Color? onPurpleSoft,
    Color? teal,
    Color? tealSoft,
    Color? onTealSoft,
    Color? scrim,
    Color? shadowOverlay,
    Color? mediaBackground,
    Color? onMedia,
    Color? onMediaMuted,
    Color? onMediaDivider,
    Color? onMediaChip,
    Color? transparent,
  }) {
    return AppColorTokens(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceSelected: surfaceSelected ?? this.surfaceSelected,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      onInverseSurface: onInverseSurface ?? this.onInverseSurface,
      onInverseMuted: onInverseMuted ?? this.onInverseMuted,
      onInverseDivider: onInverseDivider ?? this.onInverseDivider,
      onInverseChip: onInverseChip ?? this.onInverseChip,
      accentInfo: accentInfo ?? this.accentInfo,
      accentInfoSoft: accentInfoSoft ?? this.accentInfoSoft,
      positive: positive ?? this.positive,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      onPositive: onPositive ?? this.onPositive,
      onPositiveSoft: onPositiveSoft ?? this.onPositiveSoft,
      negative: negative ?? this.negative,
      negativeSoft: negativeSoft ?? this.negativeSoft,
      onNegative: onNegative ?? this.onNegative,
      onNegativeSoft: onNegativeSoft ?? this.onNegativeSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      onWarning: onWarning ?? this.onWarning,
      onWarningSoft: onWarningSoft ?? this.onWarningSoft,
      purple: purple ?? this.purple,
      purpleSoft: purpleSoft ?? this.purpleSoft,
      onPurpleSoft: onPurpleSoft ?? this.onPurpleSoft,
      teal: teal ?? this.teal,
      tealSoft: tealSoft ?? this.tealSoft,
      onTealSoft: onTealSoft ?? this.onTealSoft,
      scrim: scrim ?? this.scrim,
      shadowOverlay: shadowOverlay ?? this.shadowOverlay,
      mediaBackground: mediaBackground ?? this.mediaBackground,
      onMedia: onMedia ?? this.onMedia,
      onMediaMuted: onMediaMuted ?? this.onMediaMuted,
      onMediaDivider: onMediaDivider ?? this.onMediaDivider,
      onMediaChip: onMediaChip ?? this.onMediaChip,
      transparent: transparent ?? this.transparent,
    );
  }

  @override
  AppColorTokens lerp(covariant ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceSelected: Color.lerp(surfaceSelected, other.surfaceSelected, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      onInverseSurface: Color.lerp(
        onInverseSurface,
        other.onInverseSurface,
        t,
      )!,
      onInverseMuted: Color.lerp(onInverseMuted, other.onInverseMuted, t)!,
      onInverseDivider: Color.lerp(
        onInverseDivider,
        other.onInverseDivider,
        t,
      )!,
      onInverseChip: Color.lerp(onInverseChip, other.onInverseChip, t)!,
      accentInfo: Color.lerp(accentInfo, other.accentInfo, t)!,
      accentInfoSoft: Color.lerp(accentInfoSoft, other.accentInfoSoft, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveSoft: Color.lerp(positiveSoft, other.positiveSoft, t)!,
      onPositive: Color.lerp(onPositive, other.onPositive, t)!,
      onPositiveSoft: Color.lerp(onPositiveSoft, other.onPositiveSoft, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      negativeSoft: Color.lerp(negativeSoft, other.negativeSoft, t)!,
      onNegative: Color.lerp(onNegative, other.onNegative, t)!,
      onNegativeSoft: Color.lerp(onNegativeSoft, other.onNegativeSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      onWarningSoft: Color.lerp(onWarningSoft, other.onWarningSoft, t)!,
      purple: Color.lerp(purple, other.purple, t)!,
      purpleSoft: Color.lerp(purpleSoft, other.purpleSoft, t)!,
      onPurpleSoft: Color.lerp(onPurpleSoft, other.onPurpleSoft, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      tealSoft: Color.lerp(tealSoft, other.tealSoft, t)!,
      onTealSoft: Color.lerp(onTealSoft, other.onTealSoft, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shadowOverlay: Color.lerp(shadowOverlay, other.shadowOverlay, t)!,
      mediaBackground: Color.lerp(mediaBackground, other.mediaBackground, t)!,
      onMedia: Color.lerp(onMedia, other.onMedia, t)!,
      onMediaMuted: Color.lerp(onMediaMuted, other.onMediaMuted, t)!,
      onMediaDivider: Color.lerp(onMediaDivider, other.onMediaDivider, t)!,
      onMediaChip: Color.lerp(onMediaChip, other.onMediaChip, t)!,
      transparent: Color.lerp(transparent, other.transparent, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  ThemeData get appTheme => Theme.of(this);
  TextTheme get appTextTheme => Theme.of(this).textTheme;
  AppColorTokens get colors =>
      Theme.of(this).extension<AppColorTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppColorTokens.dark
          : AppColorTokens.light);
}
