import 'package:flutter/widgets.dart';

/// Grade de espaçamento de 4px alinhada ao estilo Uber Base.
abstract final class AppSpacing {
  static const double zero = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;

  static const double pageHorizontal = lg;
  static const double pageVertical = lg;
  static const double sectionGap = xxl;
  static const double cardPadding = lg;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: pageHorizontal,
    vertical: pageVertical,
  );
  static const EdgeInsets cardInsets = EdgeInsets.all(cardPadding);
  static const EdgeInsets listTileInsets = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
}
