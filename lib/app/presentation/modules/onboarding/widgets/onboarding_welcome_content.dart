import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import 'onboarding_press_scale.dart';
import 'onboarding_progress_indicator.dart';

class OnboardingNarrativeMoment {
  const OnboardingNarrativeMoment({
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final String eyebrow;
  final String title;
  final String description;
}

class OnboardingWelcomeContent extends StatelessWidget {
  const OnboardingWelcomeContent({
    super.key,
    required this.moment,
    required this.activeStage,
    required this.totalStages,
    required this.reduceMotion,
    required this.isNavigating,
    required this.onStepSelected,
    required this.onStartPressed,
  });

  final OnboardingNarrativeMoment moment;
  final int activeStage;
  final int totalStages;
  final bool reduceMotion;
  final bool isNavigating;
  final ValueChanged<int> onStepSelected;
  final VoidCallback onStartPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final switchDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AnimatedSwitcher(
              duration: switchDuration,
              switchInCurve: AppMotion.standard,
              switchOutCurve: AppMotion.standard,
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    ...previousChildren,
                    ?currentChild,
                  ],
                );
              },
              transitionBuilder: (child, animation) {
                if (reduceMotion) return child;
                final slide = Tween<Offset>(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: Semantics(
                key: ValueKey(activeStage),
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      moment.eyebrow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      moment.title,
                      style: textTheme.displayLarge?.copyWith(
                        color: colors.textPrimary,
                        fontSize: 34,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      moment.description,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 15.5,
                        height: 1.48,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OnboardingProgressIndicator(
          activeIndex: activeStage,
          count: totalStages,
          reduceMotion: reduceMotion,
          onStepSelected: onStepSelected,
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OnboardingPressScale(
            enabled: !isNavigating,
            reduceMotion: reduceMotion,
            child: FilledButton(
              onPressed: isNavigating ? null : onStartPressed,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                disabledBackgroundColor: colors.primary.withValues(alpha: 0.65),
                disabledForegroundColor: colors.onPrimary,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.lgAll,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              ),
              child: Row(
                children: [
                  const SizedBox(width: AppIconSize.md),
                  Expanded(
                    child: Text(
                      'Bora começar',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AppIcon(
                    AppIcons.arrowForward,
                    size: AppIconSize.md,
                    color: colors.onPrimary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
