import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';

class FilteredDataLoadingLine extends StatefulWidget {
  const FilteredDataLoadingLine({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius = AppRadius.xs,
    this.alignment = Alignment.centerLeft,
  });

  final double? width;
  final double height;
  final double borderRadius;
  final Alignment alignment;

  @override
  State<FilteredDataLoadingLine> createState() =>
      _FilteredDataLoadingLineState();
}

class _FilteredDataLoadingLineState extends State<FilteredDataLoadingLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.pulse,
    )..repeat(reverse: true);
    _opacity = Tween<double>(
      begin: 0.45,
      end: 0.9,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Align(
      alignment: widget.alignment,
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: colors.surfaceMuted,
            borderRadius: AppRadius.custom(widget.borderRadius),
          ),
        ),
      ),
    );
  }
}

class FilteredDataSkeletonCard extends StatelessWidget {
  const FilteredDataSkeletonCard({
    super.key,
    this.lineCount = 5,
    this.padding = AppSpacing.cardInsets,
  });

  final int lineCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < lineCount; index++) ...[
            FilteredDataLoadingLine(
              width: index.isEven ? 220 : 150,
              height: index == 0 ? 18 : 13,
            ),
            if (index != lineCount - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class FilteredDataLoadingOverlay extends StatelessWidget {
  const FilteredDataLoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.label = 'Atualizando...',
    this.borderRadius = AppRadius.mdAll,
  });

  final bool isLoading;
  final Widget child;
  final String label;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    final colors = context.colors;

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          IgnorePointer(child: child),
          Positioned.fill(
            child: ColoredBox(
              color: colors.background.withValues(alpha: 0.72),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md + 2,
                    vertical: AppSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(color: colors.borderSubtle),
                    boxShadow: AppShadows.overlay(colors),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Text(label, style: context.appTextTheme.labelMedium),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
