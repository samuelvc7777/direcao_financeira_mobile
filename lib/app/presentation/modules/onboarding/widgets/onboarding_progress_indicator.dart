import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';

class OnboardingProgressIndicator extends StatelessWidget {
  const OnboardingProgressIndicator({
    super.key,
    required this.activeIndex,
    required this.count,
    required this.reduceMotion,
    this.onStepSelected,
  });

  final int activeIndex;
  final int count;
  final bool reduceMotion;
  final ValueChanged<int>? onStepSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == activeIndex;
        final dot = AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 260),
          curve: AppMotion.emphasized,
          width: isActive ? 29 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? colors.primary : colors.surfaceSelected,
            borderRadius: AppRadius.pillAll,
          ),
        );

        return Semantics(
          button: onStepSelected != null,
          selected: isActive,
          label: 'Momento ${index + 1} de $count',
          child: InkWell(
            onTap: onStepSelected == null ? null : () => onStepSelected!(index),
            borderRadius: AppRadius.pillAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 3.5,
                  right: index == count - 1 ? 4 : 3.5,
                ),
                child: Center(child: dot),
              ),
            ),
          ),
        );
      }),
    );
  }
}
