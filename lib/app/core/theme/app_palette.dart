import 'package:flutter/material.dart';

/// Paleta primitiva inspirada no Uber Base Design System.
///
/// Nenhum widget ou controller deve referenciar esta classe diretamente;
/// use `context.colors` (`AppColorTokens`) ou `Theme.of(context).colorScheme`.
abstract final class AppPalette {
  // Neutros puros
  static const Color transparent = Color(0x00000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Escala de cinzas (Light)
  static const Color gray50 = Color(0xFFF6F6F6);
  static const Color gray100 = Color(0xFFEEEEEE);
  static const Color gray200 = Color(0xFFE2E2E2);
  static const Color gray300 = Color(0xFFCBCBCB);
  static const Color gray400 = Color(0xFFAFAFAF);
  static const Color gray500 = Color(0xFF757575);
  static const Color gray600 = Color(0xFF5E5E5E);
  static const Color gray700 = Color(0xFF4B4B4B);

  // Escala de cinzas (Dark)
  static const Color dark800 = Color(0xFF333333);
  static const Color dark850 = Color(0xFF292929);
  static const Color dark900 = Color(0xFF1F1F1F);
  static const Color dark950 = Color(0xFF141414);
  static const Color darkTextSecondary = Color(0xFFA6A6A6);
  static const Color darkTextTertiary = Color(0xFF808080);

  // Acento informativo (Uber Blue)
  static const Color blueLight = Color(0xFF276EF1);
  static const Color blueDark = Color(0xFF5B91F5);
  static const Color blueSoftLight = Color(0xFFEFF4FE);
  static const Color blueSoftDark = Color(0xFF13223D);

  // Semânticas: Positivo / Entradas / Sucesso
  static const Color greenLight = Color(0xFF05944F);
  static const Color greenDark = Color(0xFF3AA76D);
  static const Color greenSoftLight = Color(0xFFE6F4EC);
  static const Color greenSoftDark = Color(0xFF0E2A1C);

  // Semânticas: Negativo / Saídas / Erro
  static const Color redLight = Color(0xFFE11900);
  static const Color redDark = Color(0xFFF25138);
  static const Color redSoftLight = Color(0xFFFDECEC);
  static const Color redSoftDark = Color(0xFF33120D);

  // Semânticas: Alerta / Atenção / Metas
  static const Color amberLight = Color(0xFF9A6700);
  static const Color amberBright = Color(0xFFFFC043);
  static const Color amberSoftLight = Color(0xFFFFF3D6);
  static const Color amberSoftDark = Color(0xFF33270D);

  // Apoio discreto para gráficos / categorias / cartões sem cor de domínio
  static const Color purpleLight = Color(0xFF6B21A8);
  static const Color purpleDark = Color(0xFFC084FC);
  static const Color purpleSoftLight = Color(0xFFF3E8FF);
  static const Color purpleSoftDark = Color(0xFF281538);

  static const Color tealLight = Color(0xFF0E7490);
  static const Color tealDark = Color(0xFF22D3EE);
  static const Color tealSoftLight = Color(0xFFE6F7FA);
  static const Color tealSoftDark = Color(0xFF0D2830);

  // Overlays e scrims
  static const Color scrimLight = Color(0x80000000);
  static const Color scrimDark = Color(0xB3000000);
  static const Color shadowOverlay = Color(0x2E000000);
  static const Color onMediaWhite = Color(0xFFFFFFFF);
  static const Color onMediaMuted = Color(0xCCFFFFFF);
  static const Color onMediaDivider = Color(0x33FFFFFF);
  static const Color onMediaChip = Color(0x26FFFFFF);
  static const Color mediaBackground = Color(0xFF000000);

  // Cores padrão para entidades criadas pelo usuário (seletor de cor)
  static const String entityHexCyan = '#0E7490';
  static const String entityHexBlue = '#276EF1';
  static const String entityHexPurple = '#6B21A8';
  static const String entityHexGreen = '#05944F';
  static const String entityHexAmber = '#9A6700';
  static const String entityHexRed = '#E11900';
  static const String entityHexBlack = '#141414';
}

/// Cores de continuidade artística do cenário Rive aprovado (`boas-vindas-fastback.riv`).
/// Isoladas aqui para manter o céu e o asfalto sem emendas ou barras nas bordas.
abstract final class OnboardingScenePalette {
  static const Color skyTop = Color(0xFFFFAC85);
  static const Color skyHorizon = Color(0xFFFFC9A0);
  static const Color roadBottom = Color(0xFF122047);
  static const Color roadMid = Color(0xFF1D2F5E);
  static const Color accentSun = Color(0xFFFFE5B8);
}
