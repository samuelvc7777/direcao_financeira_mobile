import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_motion.dart';

/// Efeito sutil de escala no toque sem disputar a arena de gestos com
/// `FilledButton` ou `InkWell` filhos.
class OnboardingPressScale extends StatefulWidget {
  const OnboardingPressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.reduceMotion = false,
  });

  final Widget child;
  final bool enabled;
  final bool reduceMotion;

  @override
  State<OnboardingPressScale> createState() => _OnboardingPressScaleState();
}

class _OnboardingPressScaleState extends State<OnboardingPressScale> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed == pressed || !mounted) return;
    setState(() => _isPressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.enabled && !widget.reduceMotion && _isPressed
        ? 0.97
        : 1.0;

    return Listener(
      onPointerDown: widget.enabled
          ? (_) {
              _setPressed(true);
              if (!widget.reduceMotion) {
                HapticFeedback.selectionClick();
              }
            }
          : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: scale,
        duration: widget.reduceMotion ? Duration.zero : AppMotion.instant,
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
