import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';

import '../../../../core/theme/app_palette.dart';
export '../../../../core/theme/app_palette.dart' show OnboardingScenePalette;

typedef OnboardingSceneBuilder =
    Widget Function(
      BuildContext context,
      OnboardingRivePlaybackController playbackController,
    );

/// Contrato mínimo para controlar a reprodução da cena Rive sem recriá-la.
class OnboardingRivePlaybackController extends ChangeNotifier {
  _OnboardingWelcomePainter? _painter;
  bool _pendingPaused = false;
  bool _pendingReduceMotion = false;
  double? _pendingSeekSeconds;
  bool _hasPendingRestart = false;

  void _attach(_OnboardingWelcomePainter painter) {
    _painter = painter;
    if (_pendingReduceMotion) {
      painter.setReduceMotion(true);
    }
    if (_pendingSeekSeconds != null) {
      painter.seekTo(_pendingSeekSeconds!);
      _pendingSeekSeconds = null;
    } else if (_hasPendingRestart) {
      _hasPendingRestart = false;
      painter.restart();
    }
    if (_pendingPaused) {
      painter.setPaused(true);
    }
  }

  void _detach(_OnboardingWelcomePainter painter) {
    if (identical(_painter, painter)) {
      _painter = null;
    }
  }

  void restart() {
    _pendingSeekSeconds = null;
    final painter = _painter;
    if (painter == null) {
      _hasPendingRestart = true;
      return;
    }
    _hasPendingRestart = false;
    painter.restart();
  }

  void seekTo(double seconds) {
    final painter = _painter;
    if (painter == null) {
      _pendingSeekSeconds = seconds;
      return;
    }
    _pendingSeekSeconds = null;
    painter.seekTo(seconds);
  }

  void setPaused(bool paused) {
    _pendingPaused = paused;
    _painter?.setPaused(paused);
  }

  void setReduceMotion(bool reduceMotion) {
    _pendingReduceMotion = reduceMotion;
    _painter?.setReduceMotion(reduceMotion);
  }
}

/// Painter nativo Rive (0.15.x / rive_native) com controle exato de tempo,
/// pausa/retomada, reinício sem recarregar o arquivo e parada ociosa ao final.
final class _OnboardingWelcomePainter extends rive.BasicArtboardPainter {
  _OnboardingWelcomePainter({
    required this.animation,
    required this.durationSeconds,
    required this.onElapsedChanged,
    required this.onCompleted,
    required bool reduceMotion,
    required bool paused,
  }) : _reduceMotion = reduceMotion,
       _paused = paused,
       super(fit: rive.Fit.contain, alignment: Alignment.bottomCenter);

  final rive.Animation animation;
  final double durationSeconds;
  final ValueChanged<double> onElapsedChanged;
  final VoidCallback onCompleted;

  double _elapsed = 0;
  bool _paused;
  bool _reduceMotion;
  bool _completed = false;
  bool _needsImmediateApply = true;
  bool _disposed = false;

  double get elapsed => _elapsed;

  @override
  void artboardChanged(rive.Artboard artboard) {
    super.artboardChanged(artboard);
    _applyCurrentFrame();
  }

  void _applyCurrentFrame() {
    final currentArtboard = artboard;
    if (_disposed || currentArtboard == null) return;
    animation.time = _elapsed.clamp(0.0, durationSeconds);
    animation.apply();
    currentArtboard.advance(0);
    _needsImmediateApply = false;
  }

  bool _advanceAnimation(double deltaSeconds) {
    final currentArtboard = artboard;
    if (_disposed || currentArtboard == null || deltaSeconds <= 0) {
      return false;
    }
    animation.advanceAndApply(deltaSeconds);
    currentArtboard.advance(0);
    return true;
  }

  void restart() {
    if (_disposed) return;
    _elapsed = 0;
    _completed = false;
    _paused = false;
    _needsImmediateApply = true;
    _applyCurrentFrame();
    onElapsedChanged(_elapsed);
    scheduleRepaint();
    notifyListeners();
  }

  void seekTo(double seconds) {
    if (_disposed) return;
    _elapsed = seconds.clamp(0.0, durationSeconds);
    _completed = _elapsed >= durationSeconds;
    _needsImmediateApply = true;
    _applyCurrentFrame();
    onElapsedChanged(_elapsed);
    scheduleRepaint();
    notifyListeners();
  }

  void setPaused(bool paused) {
    if (_disposed || _paused == paused) return;
    _paused = paused;
    if (!_paused && !_completed && !_reduceMotion) {
      scheduleRepaint();
      notifyListeners();
    }
  }

  void setReduceMotion(bool reduceMotion) {
    if (_disposed || _reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      scheduleRepaint();
    } else if (!_paused && !_completed) {
      scheduleRepaint();
      notifyListeners();
    }
  }

  @override
  bool advance(double elapsedSeconds) {
    if (_disposed) return false;
    if (_needsImmediateApply) {
      _applyCurrentFrame();
    }

    if (_reduceMotion || _paused || _completed) {
      return false;
    }

    final safeDelta = elapsedSeconds.isFinite && elapsedSeconds > 0
        ? elapsedSeconds.clamp(0.0, 0.1)
        : 0.0;
    final next = (_elapsed + safeDelta).clamp(0.0, durationSeconds);
    final step = next - _elapsed;
    _elapsed = next;

    if (step > 0) {
      _advanceAnimation(step);
      onElapsedChanged(_elapsed);
    }

    if (_elapsed >= durationSeconds) {
      _completed = true;
      onCompleted();
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class OnboardingRiveScene extends StatefulWidget {
  const OnboardingRiveScene({
    super.key,
    required this.playbackController,
    required this.onDurationResolved,
    required this.onElapsedChanged,
    required this.onCompleted,
    required this.reduceMotion,
    this.isPaused = false,
    this.fit = rive.Fit.contain,
    this.alignment = Alignment.bottomCenter,
    this.assetPath = defaultAssetPath,
    this.transparent = false,
    this.fallback,
    this.sceneBuilderOverride,
  });

  static const String defaultAssetPath =
      'assets/animations/onboarding_welcome.riv';
  static const String preferredArtboardName = 'Do volante à carteira';
  static const String preferredAnimationName = 'Da corrida à carteira';
  static const double fallbackDurationSeconds = 8.0;

  final OnboardingRivePlaybackController playbackController;
  final ValueChanged<double> onDurationResolved;
  final ValueChanged<double> onElapsedChanged;
  final VoidCallback onCompleted;
  final bool reduceMotion;
  final bool isPaused;
  final rive.Fit fit;
  final Alignment alignment;
  final String assetPath;
  final bool transparent;
  final Widget? fallback;

  /// Permite isolar o renderizador nativo C++ em testes de widget sem remover
  /// a integração real com o Rive em produção.
  final OnboardingSceneBuilder? sceneBuilderOverride;

  @override
  State<OnboardingRiveScene> createState() => _OnboardingRiveSceneState();
}

class _OnboardingRiveSceneState extends State<OnboardingRiveScene> {
  static Future<rive.RiveNativeInit>? _riveInitFuture;

  rive.File? _file;
  rive.Artboard? _artboard;
  rive.Animation? _animation;
  _OnboardingWelcomePainter? _painter;

  bool _isLoading = true;
  bool _hasError = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    if (widget.sceneBuilderOverride != null) {
      _isLoading = false;
      return;
    }
    unawaited(_loadRiveAsset());
  }

  @override
  void didUpdateWidget(covariant OnboardingRiveScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    final painter = _painter;
    if (painter != null) {
      if (widget.fit != oldWidget.fit) {
        painter.fit = widget.fit;
        painter.scheduleRepaint();
      }
      if (widget.alignment != oldWidget.alignment) {
        painter.alignment = widget.alignment;
        painter.scheduleRepaint();
      }
      if (widget.reduceMotion != oldWidget.reduceMotion) {
        painter.setReduceMotion(widget.reduceMotion);
      }
      if (widget.isPaused != oldWidget.isPaused) {
        painter.setPaused(widget.isPaused);
      }
    }
  }

  Future<rive.RiveNativeInit> _ensureRiveInitialized() {
    return _riveInitFuture ??= rive.RiveNative.init().then((result) {
      if (result is rive.RiveNativeInitFailed) {
        _riveInitFuture = null;
      }
      return result;
    });
  }

  Future<void> _loadRiveAsset() async {
    rive.File? loadedFile;
    rive.Artboard? loadedArtboard;
    rive.Animation? loadedAnimation;

    try {
      final initResult = await _ensureRiveInitialized();
      if (_disposed) return;

      // Para uma cena vetorial única de boas-vindas (sem scripts ou bitmaps),
      // Factory.flutter pinta diretamente no Canvas do Flutter (Impeller/Skia),
      // evitando textura offscreen/SurfaceProducer sujeita a travamento em Android release.
      final riveFactory = switch (initResult) {
        rive.RiveNativeReady() => rive.Factory.flutter,
        rive.RiveRendererUnavailable() => rive.Factory.flutter,
        rive.RiveNativeInitFailed() => null,
      };
      if (riveFactory == null) {
        throw StateError('RiveNativeInitFailed');
      }

      loadedFile = await rive.File.asset(
        widget.assetPath,
        riveFactory: riveFactory,
      );
      if (_disposed) {
        loadedFile?.dispose();
        return;
      }
      if (loadedFile == null) {
        throw StateError('Arquivo Rive retornou nulo: ${widget.assetPath}');
      }

      loadedArtboard =
          loadedFile.artboard(OnboardingRiveScene.preferredArtboardName) ??
          loadedFile.defaultArtboard() ??
          loadedFile.artboardAt(0);
      if (loadedArtboard == null) {
        throw StateError('Nenhum artboard encontrado em ${widget.assetPath}');
      }

      loadedAnimation = _selectMainAnimation(loadedArtboard);
      if (loadedAnimation == null) {
        throw StateError('Nenhuma animação encontrada em ${widget.assetPath}');
      }

      final duration =
          loadedAnimation.duration.isFinite && loadedAnimation.duration > 0
          ? loadedAnimation.duration
          : OnboardingRiveScene.fallbackDurationSeconds;

      debugPrint(
        '[OnboardingRiveScene] Loaded artboard="${loadedArtboard.name}" '
        'bounds=${loadedArtboard.bounds} '
        'animation="${loadedAnimation.name}" '
        'duration=${duration.toStringAsFixed(2)}s '
        'animations=${loadedArtboard.animationCount()} '
        'stateMachines=${loadedArtboard.stateMachineCount()} '
        'factory=${riveFactory == rive.Factory.rive ? 'rive' : 'flutter'}',
      );

      final painter =
          _OnboardingWelcomePainter(
              animation: loadedAnimation,
              durationSeconds: duration,
              onElapsedChanged: (elapsed) {
                if (!_disposed) {
                  widget.onElapsedChanged(elapsed);
                }
              },
              onCompleted: () {
                if (!_disposed) {
                  widget.onCompleted();
                }
              },
              reduceMotion: widget.reduceMotion,
              paused: widget.isPaused,
            )
            ..fit = widget.fit
            ..alignment = widget.alignment;

      _file = loadedFile;
      _artboard = loadedArtboard;
      _animation = loadedAnimation;
      _painter = painter;

      widget.onDurationResolved(duration);
      widget.playbackController._attach(painter);

      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (error, stackTrace) {
      loadedAnimation?.dispose();
      loadedArtboard?.dispose();
      loadedFile?.dispose();
      debugPrint('[OnboardingRiveScene] Falha ao carregar cena Rive: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!_disposed && mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  rive.Animation? _selectMainAnimation(rive.Artboard artboard) {
    final named = artboard.animationNamed(
      OnboardingRiveScene.preferredAnimationName,
    );
    if (named != null) {
      return named;
    }

    final count = artboard.animationCount();
    if (count <= 0) {
      return null;
    }

    // Caso a exportação remova o nome da timeline principal, escolhe a animação
    // de maior duração para evitar selecionar uma "Timeline 1" vazia de 1s.
    var bestIndex = 0;
    var bestDuration = -1.0;
    for (var i = 0; i < count; i++) {
      final candidate = artboard.animationAt(i);
      final duration = candidate.duration.isFinite ? candidate.duration : -1.0;
      if (duration > bestDuration) {
        bestDuration = duration;
        bestIndex = i;
      }
      candidate.dispose();
    }

    return artboard.animationAt(bestIndex);
  }

  @override
  void dispose() {
    _disposed = true;
    final painter = _painter;
    if (painter != null) {
      widget.playbackController._detach(painter);
      painter.dispose();
    }
    _animation?.dispose();
    _artboard?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final override = widget.sceneBuilderOverride;
    final content = switch ((override != null, _isLoading, _hasError)) {
      (true, _, _) => override!(context, widget.playbackController),
      (false, true, _) => widget.transparent
          ? const SizedBox.expand()
          : const _OnboardingScenePlaceholder(),
      (false, false, true) => widget.fallback ?? const _OnboardingSceneFallback(),
      (false, false, false) when _artboard != null && _painter != null =>
        RepaintBoundary(
          child: rive.RiveArtboardWidget(
            artboard: _artboard!,
            painter: _painter!,
            // Enquanto avança, garante repaint em todo frame; ao pausar/concluir,
            // advance() retorna false e o ticker para completamente.
            drawOptimization: rive.DrawOptimization.alwaysDraw,
          ),
        ),
      _ => widget.fallback ?? const _OnboardingSceneFallback(),
    };

    if (widget.transparent) return ExcludeSemantics(child: content);

    return ExcludeSemantics(
      child: CustomPaint(
        painter: const OnboardingScenePainter(
          stops: [0.0, 0.56, 0.56, 1.0],
          colors: [
            OnboardingScenePalette.skyTop,
            OnboardingScenePalette.skyTop,
            OnboardingScenePalette.roadBottom,
            OnboardingScenePalette.roadBottom,
          ],
        ),
        child: content,
      ),
    );
  }
}

class _OnboardingScenePlaceholder extends StatelessWidget {
  const _OnboardingScenePlaceholder();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const OnboardingScenePainter(
        colors: [
          OnboardingScenePalette.skyTop,
          OnboardingScenePalette.skyHorizon,
          OnboardingScenePalette.roadMid,
          OnboardingScenePalette.roadBottom,
        ],
        stops: [0.0, 0.56, 0.72, 1.0],
      ),
      child: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

/// Fallback visual coerente com a identidade do aplicativo caso o runtime Rive
/// falhe ao inicializar ou decodificar o arquivo. Não exibe erros técnicos.
class _OnboardingSceneFallback extends StatelessWidget {
  const _OnboardingSceneFallback();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CustomPaint(
      painter: const OnboardingScenePainter(
        colors: [
          OnboardingScenePalette.skyTop,
          OnboardingScenePalette.skyHorizon,
          OnboardingScenePalette.roadMid,
          OnboardingScenePalette.roadBottom,
        ],
        stops: [0.0, 0.52, 0.68, 1.0],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FallbackBadge(
                icon: AppIcons.car,
                background: colors.accentInfoSoft,
                iconColor: colors.accentInfo,
              ),
              const SizedBox(width: AppSpacing.md),
              _FallbackBadge(
                icon: AppIcons.location,
                background: OnboardingScenePalette.accentSun,
                iconColor: OnboardingScenePalette.roadBottom,
                size: 62,
              ),
              const SizedBox(width: AppSpacing.md),
              _FallbackBadge(
                icon: AppIcons.wallet,
                background: colors.positiveSoft,
                iconColor: colors.positive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackBadge extends StatelessWidget {
  const _FallbackBadge({
    required this.icon,
    required this.background,
    required this.iconColor,
    this.size = 54,
  });

  final IconData icon;
  final Color background;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.lgAll,
      ),
      child: Center(
        child: AppIcon(
          icon,
          size: size > 56 ? AppIconSize.xl : AppIconSize.lg,
          color: iconColor,
        ),
      ),
    );
  }
}

/// Extends the Rive artwork to the viewport edges and paints its loading frame.
class OnboardingScenePainter extends CustomPainter {
  const OnboardingScenePainter({required this.colors, this.stops});
  final List<Color> colors;
  final List<double>? stops;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        colors,
        stops,
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(OnboardingScenePainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.stops != stops;
}
