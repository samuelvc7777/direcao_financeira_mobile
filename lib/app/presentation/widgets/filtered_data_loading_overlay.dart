import 'package:flutter/material.dart';
import 'package:get/get.dart';

class FilteredDataLoadingLine extends StatefulWidget {
  const FilteredDataLoadingLine({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius = 999,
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
      duration: const Duration(milliseconds: 920),
    )..repeat(reverse: true);
    _opacity = Tween<double>(
      begin: 0.34,
      end: 0.74,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Align(
      alignment: widget.alignment,
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: colorScheme.onSurface.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(widget.borderRadius),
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
    this.padding = const EdgeInsets.all(18),
  });

  final int lineCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < lineCount; index++) ...[
            FilteredDataLoadingLine(
              width: index.isEven ? 220 : 150,
              height: index == 0 ? 18 : 13,
            ),
            if (index != lineCount - 1) const SizedBox(height: 14),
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
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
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

    final colorScheme = context.theme.colorScheme;

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          IgnorePointer(child: child),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.72),
              ),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colorScheme.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
