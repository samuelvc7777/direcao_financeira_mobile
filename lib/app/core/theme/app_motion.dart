import 'package:flutter/animation.dart';

/// Durações e curvas de animação padronizadas.
abstract final class AppMotion {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration sheet = Duration(milliseconds: 280);
  static const Duration pulse = Duration(milliseconds: 950);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;
}
