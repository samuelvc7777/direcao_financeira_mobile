import 'package:flutter/widgets.dart';

import 'app_color_tokens.dart';

/// Elevação flat por padrão; apenas overlays flutuantes recebem sombra sutil.
abstract final class AppShadows {
  static const List<BoxShadow> none = [];

  static List<BoxShadow> overlay(AppColorTokens colors) => [
    BoxShadow(
      color: colors.shadowOverlay,
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}
