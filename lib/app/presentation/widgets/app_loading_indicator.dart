import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';

enum AppLoadingSize { compact, regular, large }

class AppLoadingIndicator extends StatefulWidget {
  const AppLoadingIndicator({
    super.key,
    this.accentColor,
    this.size = AppLoadingSize.regular,
    this.label,
    this.onDark = false,
  });

  final Color? accentColor;
  final AppLoadingSize size;
  final String? label;
  final bool onDark;

  @override
  State<AppLoadingIndicator> createState() => _AppLoadingIndicatorState();
}

class _AppLoadingIndicatorState extends State<AppLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.pulse,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final dimensions = _dimensionsFor(widget.size);
    final accent =
        widget.accentColor ?? (widget.onDark ? colors.onMedia : colors.primary);
    final foreground = widget.onDark ? colors.onMedia : colors.textPrimary;
    final subtitleColor = widget.onDark
        ? colors.onMediaMuted
        : colors.textSecondary;

    if (widget.size == AppLoadingSize.compact && widget.label == null) {
      return SizedBox.square(
        dimension: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(accent),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: dimensions.containerSize,
              height: dimensions.containerSize,
              padding: EdgeInsets.all(dimensions.containerPadding),
              decoration: BoxDecoration(
                color: widget.onDark
                    ? colors.onMediaChip
                    : colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(dimensions.containerRadius),
                border: Border.all(
                  color: widget.onDark
                      ? colors.onMediaDivider
                      : colors.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(
                  3,
                  (index) => Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: dimensions.barSpacing / 2,
                    ),
                    child: _AnimatedLoadingBar(
                      progress: _controller.value,
                      index: index,
                      color: accent,
                      width: dimensions.barWidth,
                      minHeight: dimensions.barMinHeight,
                      maxHeight: dimensions.barMaxHeight,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.label != null) ...[
              SizedBox(height: dimensions.labelSpacing),
              Text(
                widget.label!,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(color: foreground),
              ),
              SizedBox(height: dimensions.captionSpacing),
              Text(
                'Aguarde um instante',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: subtitleColor),
              ),
            ],
          ],
        );
      },
    );
  }

  _LoadingDimensions _dimensionsFor(AppLoadingSize size) {
    switch (size) {
      case AppLoadingSize.compact:
        return const _LoadingDimensions(
          containerSize: 18,
          containerPadding: 4,
          containerRadius: AppRadius.xs,
          barWidth: 2,
          barMinHeight: 4,
          barMaxHeight: 8,
          barSpacing: 1,
          labelSpacing: AppSpacing.sm,
          captionSpacing: 2,
        );
      case AppLoadingSize.large:
        return const _LoadingDimensions(
          containerSize: 76,
          containerPadding: AppSpacing.lg,
          containerRadius: AppRadius.md,
          barWidth: 6,
          barMinHeight: 14,
          barMaxHeight: 34,
          barSpacing: 6,
          labelSpacing: AppSpacing.lg,
          captionSpacing: AppSpacing.xs,
        );
      case AppLoadingSize.regular:
        return const _LoadingDimensions(
          containerSize: 60,
          containerPadding: AppSpacing.md,
          containerRadius: AppRadius.md,
          barWidth: 5,
          barMinHeight: 12,
          barMaxHeight: 26,
          barSpacing: 4,
          labelSpacing: AppSpacing.md,
          captionSpacing: AppSpacing.xs,
        );
    }
  }
}

class AppLoadingScreen extends StatelessWidget {
  const AppLoadingScreen({
    super.key,
    this.label = 'Carregando dados',
    this.accentColor,
    this.onDark = false,
  });

  final String label;
  final Color? accentColor;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: AppLoadingIndicator(
          accentColor: accentColor,
          size: AppLoadingSize.large,
          label: label,
          onDark: onDark,
        ),
      ),
    );
  }
}

class AppLoadingBanner extends StatelessWidget {
  const AppLoadingBanner({
    super.key,
    this.label = 'Sincronizando',
    this.accentColor,
  });

  final String label;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      bottom: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm + 2,
          AppSpacing.lg,
          0,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.borderSubtle),
          boxShadow: AppShadows.overlay(colors),
        ),
        child: Row(
          children: [
            AppLoadingIndicator(
              accentColor: accentColor,
              size: AppLoadingSize.compact,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(label, style: context.appTextTheme.labelLarge),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedLoadingBar extends StatelessWidget {
  const _AnimatedLoadingBar({
    required this.progress,
    required this.index,
    required this.color,
    required this.width,
    required this.minHeight,
    required this.maxHeight,
  });

  final double progress;
  final int index;
  final Color color;
  final double width;
  final double minHeight;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final shiftedProgress = (progress + (index * 0.18)) % 1.0;
    final wave = shiftedProgress < 0.5
        ? shiftedProgress / 0.5
        : (1 - shiftedProgress) / 0.5;
    final eased = Curves.easeInOut.transform(wave.clamp(0.0, 1.0));
    final height = minHeight + ((maxHeight - minHeight) * eased);
    final opacity = 0.35 + (0.65 * eased);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        borderRadius: AppRadius.xsAll,
      ),
    );
  }
}

class _LoadingDimensions {
  const _LoadingDimensions({
    required this.containerSize,
    required this.containerPadding,
    required this.containerRadius,
    required this.barWidth,
    required this.barMinHeight,
    required this.barMaxHeight,
    required this.barSpacing,
    required this.labelSpacing,
    required this.captionSpacing,
  });

  final double containerSize;
  final double containerPadding;
  final double containerRadius;
  final double barWidth;
  final double barMinHeight;
  final double barMaxHeight;
  final double barSpacing;
  final double labelSpacing;
  final double captionSpacing;
}
