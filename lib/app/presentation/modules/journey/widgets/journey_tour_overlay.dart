import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../onboarding/widgets/onboarding_rive_scene.dart';
import 'journey_tour_mascot.dart';
import 'journey_tour_targets.dart';

/// Guia com destaque sobre os controles reais da Jornada ou de Finanças.
class JourneyTourOverlay extends StatefulWidget {
  const JourneyTourOverlay({
    super.key,
    required this.steps,
    required this.isReplay,
    required this.onSelectTab,
    required this.onComplete,
    this.onConfigureFinance,
    this.finishLabel = 'Começar a trabalhar',
    this.configureLabel = 'Configurar minhas finanças',
    required this.onSkip,
    this.mascotSceneBuilderOverride,
  });

  final List<JourneyTourStep> steps;
  final bool isReplay;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onComplete;
  final VoidCallback? onConfigureFinance;
  final String finishLabel;
  final String configureLabel;
  final VoidCallback onSkip;

  /// Permite isolar o renderizador Rive nativo em testes de widget.
  final OnboardingSceneBuilder? mascotSceneBuilderOverride;

  @override
  State<JourneyTourOverlay> createState() => _JourneyTourOverlayState();
}

class _JourneyTourOverlayState extends State<JourneyTourOverlay> {
  int _index = 0;
  int _lastTabIndex = 0;
  Rect? _targetRect;
  bool _measuring = false;
  int _measureGeneration = 0;

  JourneyTourStep get _currentStep => widget.steps[_index];
  bool get _isFirst => _index == 0;
  bool get _isLast => _index == widget.steps.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_prepareStep(_index, direction: 1));
    });
  }

  Future<void> _prepareStep(
    int requestedIndex, {
    required int direction,
  }) async {
    final generation = ++_measureGeneration;
    if (requestedIndex < 0 || requestedIndex >= widget.steps.length) return;

    final step = widget.steps[requestedIndex];
    final changedTab = step.tabIndex != _lastTabIndex;
    _lastTabIndex = step.tabIndex;
    widget.onSelectTab(step.tabIndex);

    if (mounted) {
      setState(() {
        _index = requestedIndex;
        _targetRect = null;
        _measuring = step.targetKey != null || step.fallbackTargetKey != null;
      });
    }

    if (changedTab) {
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!mounted || generation != _measureGeneration) return;
    }

    await _waitForFrame();
    if (!mounted || generation != _measureGeneration) return;

    var resolvedKey = _findMountedKey(step);
    if (resolvedKey == null && step.optional) {
      final nextIndex = requestedIndex + direction;
      if (nextIndex >= 0 && nextIndex < widget.steps.length) {
        await _prepareStep(nextIndex, direction: direction);
        return;
      }
    }

    if (resolvedKey != null) {
      final keyContext = resolvedKey.currentContext;
      if (keyContext != null && keyContext.mounted) {
        try {
          await Scrollable.ensureVisible(
            keyContext,
            alignment: 0.35,
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 260,
            ),
            curve: Curves.easeOutCubic,
          );
        } catch (_) {
          // Widgets fixos (AppBar, TabBar, FAB) não estão dentro de Scrollable.
        }
      }
      if (!mounted || generation != _measureGeneration) return;
      await _waitForFrame();
      if (!mounted || generation != _measureGeneration) return;
    }

    resolvedKey = _findMountedKey(step);
    final rect = resolvedKey != null ? _measureGlobalRect(resolvedKey) : null;
    if (mounted && generation == _measureGeneration) {
      setState(() {
        _targetRect = rect;
        _measuring = false;
      });
    }
  }

  GlobalKey? _findMountedKey(JourneyTourStep step) {
    final primary = step.targetKey;
    if (primary?.currentContext != null && primary!.currentContext!.mounted) {
      return primary;
    }
    final fallback = step.fallbackTargetKey;
    if (fallback?.currentContext != null && fallback!.currentContext!.mounted) {
      return fallback;
    }
    return null;
  }

  Rect? _measureGlobalRect(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null || !ctx.mounted) return null;
    final renderObject = ctx.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final size = renderObject.size;
    if (size.isEmpty) return null;
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final rect = topLeft & size;
    final screen = MediaQuery.sizeOf(context);
    final padded = rect.inflate(6);
    final clampedLeft = padded.left.clamp(4.0, screen.width - 4.0);
    final clampedTop = padded.top.clamp(4.0, screen.height - 4.0);
    final clampedRight = padded.right.clamp(
      clampedLeft + 1.0,
      screen.width - 4.0,
    );
    final clampedBottom = padded.bottom.clamp(
      clampedTop + 1.0,
      screen.height - 4.0,
    );
    return Rect.fromLTRB(clampedLeft, clampedTop, clampedRight, clampedBottom);
  }

  Future<void> _waitForFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    return completer.future;
  }

  void _goNext() {
    if (_isLast) {
      widget.onComplete();
      return;
    }
    unawaited(_prepareStep(_index + 1, direction: 1));
  }

  void _goBack() {
    if (_isFirst) return;
    unawaited(_prepareStep(_index - 1, direction: -1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appTextTheme;
    final screen = MediaQuery.sizeOf(context);
    final safePadding = MediaQuery.paddingOf(context);
    final step = _currentStep;
    final rect = _targetRect;
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(
                painter: _SpotlightScrimPainter(
                  targetRect: rect,
                  scrimColor: colors.scrim.withValues(alpha: 0.72),
                  borderColor: colors.primary,
                ),
              ),
            ),
          ),
          _buildPositionedCard(
            context: context,
            screen: screen,
            safePadding: safePadding,
            rect: rect,
            reduce: reduce,
            child: _TourTooltipCard(
              direction: rect == null
                  ? 0
                  : rect.center.dy < screen.height / 2
                  ? -1
                  : 1,
              colors: colors,
              text: text,
              step: step,
              stepNumber: _index + 1,
              totalSteps: widget.steps.length,
              isFirst: _isFirst,
              isLast: _isLast,
              isReplay: widget.isReplay,
              measuring: _measuring,
              mascotSceneBuilderOverride: widget.mascotSceneBuilderOverride,
              onBack: _goBack,
              onNext: _goNext,
              onSkip: widget.onSkip,
              onConfigureFinance: widget.onConfigureFinance,
              finishLabel: widget.finishLabel,
              configureLabel: widget.configureLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPositionedCard({
    required BuildContext context,
    required Size screen,
    required EdgeInsets safePadding,
    required Rect? rect,
    required bool reduce,
    required Widget child,
  }) {
    const horizontalMargin = 16.0;
    const gap = 16.0;
    final maxWidth = (screen.width - horizontalMargin * 2).clamp(240.0, 440.0);
    final left = ((screen.width - maxWidth) / 2).clamp(
      horizontalMargin,
      screen.width - horizontalMargin,
    );

    if (rect == null) {
      return SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: horizontalMargin,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 220),
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    final minTop = safePadding.top + 8.0;
    final minBottom = safePadding.bottom + 8.0;
    final spaceBelow = (screen.height - minBottom) - (rect.bottom + gap);
    final spaceAbove = (rect.top - gap) - minTop;
    final placeBelow = spaceBelow >= 340 || spaceBelow >= spaceAbove;
    final availableHeight = (placeBelow ? spaceBelow : spaceAbove).clamp(
      0.0,
      screen.height * 0.62,
    );

    if (availableHeight < 150) {
      return SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: horizontalMargin,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 220),
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: left,
      width: maxWidth,
      top: placeBelow ? (rect.bottom + gap) : null,
      bottom: placeBelow ? null : (screen.height - rect.top + gap),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: availableHeight),
        child: SingleChildScrollView(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reduce ? 0 : 200),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TourTooltipCard extends StatelessWidget {
  const _TourTooltipCard({
    required this.direction,
    required this.colors,
    required this.text,
    required this.step,
    required this.stepNumber,
    required this.totalSteps,
    required this.isFirst,
    required this.isLast,
    required this.isReplay,
    required this.measuring,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
    required this.onConfigureFinance,
    required this.finishLabel,
    required this.configureLabel,
    this.mascotSceneBuilderOverride,
  });

  final AppColorTokens colors;
  final TextTheme text;
  final JourneyTourStep step;
  final double direction;
  final int stepNumber;
  final int totalSteps;
  final bool isFirst;
  final bool isLast;
  final bool isReplay;
  final bool measuring;
  final OnboardingSceneBuilder? mascotSceneBuilderOverride;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback? onConfigureFinance;
  final String finishLabel;
  final String configureLabel;

  @override
  Widget build(BuildContext context) {
    final progress = stepNumber / totalSteps;

    return Container(
      key: ValueKey(step.id),
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: colors.scrim.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(step.icon, size: 14, color: colors.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          step.badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$stepNumber/$totalSteps',
                style: text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!isLast) ...[
                const SizedBox(width: AppSpacing.xs),
                InkWell(
                  onTap: onSkip,
                  borderRadius: AppRadius.smAll,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Text(
                      'Pular',
                      style: text.labelSmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: colors.surfaceMuted,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final compact =
                  width < 340 ||
                  MediaQuery.textScalerOf(context).scale(16) > 18;
              final height = (width * (compact ? 0.50 : 0.44)).clamp(
                112.0,
                184.0,
              );
              final description = Text(
                step.description,
                style: text.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      JourneyTourMascot(
                        direction: direction,
                        mood: step.mascotMood,
                        clip: measuring
                            ? null
                            : '${step.id is JourneyTourStepId ? 'j' : 'f'}_${step.id.name}',
                        size: height,
                        sceneBuilderOverride: mascotSceneBuilderOverride,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              style: text.titleMedium?.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            if (!compact) ...[
                              const SizedBox(height: 4),
                              description,
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (compact) ...[
                    const SizedBox(height: AppSpacing.sm),
                    description,
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (isLast && !isReplay && onConfigureFinance != null) ...[
            FilledButton.icon(
              onPressed: onNext,
              icon: const AppIcon(AppIcons.checkCircle, size: 18),
              label: Text(finishLabel),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: onConfigureFinance,
              child: Text(configureLabel),
            ),
          ] else
            Row(
              children: [
                if (!isFirst) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: measuring ? null : onBack,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('Anterior'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: measuring ? null : onNext,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    child: Text(
                      isLast
                          ? 'Entendi'
                          : (isFirst ? 'Começar tour' : 'Próximo'),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  const _SpotlightScrimPainter({
    required this.targetRect,
    required this.scrimColor,
    required this.borderColor,
  });

  final Rect? targetRect;
  final Color scrimColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final rect = targetRect;

    if (rect == null) {
      canvas.drawPath(fullPath, Paint()..color = scrimColor);
      return;
    }

    final cutout = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    final holePath = Path()..addRRect(cutout);
    final dimmedPath = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );

    canvas.drawPath(dimmedPath, Paint()..color = scrimColor);
    canvas.drawRRect(
      cutout,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_SpotlightScrimPainter oldDelegate) =>
      oldDelegate.targetRect != targetRect ||
      oldDelegate.scrimColor != scrimColor ||
      oldDelegate.borderColor != borderColor;
}
