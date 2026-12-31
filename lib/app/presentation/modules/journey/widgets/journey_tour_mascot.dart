import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

import 'dart:ui' as ui;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import '../../onboarding/widgets/onboarding_rive_scene.dart';
import 'capi_voice.dart';
import 'capi_painter.dart';

const String kJourneyMascotRiveAsset = 'assets/animations/capi.riv';

enum JourneyMascotMood { welcome, explain, action, celebrate }

class JourneyTourMascot extends StatefulWidget {
  const JourneyTourMascot({
    super.key,
    required this.mood,
    this.size = 156,
    this.direction = 0,
    this.clip,
    this.onEnd,
    this.sceneBuilderOverride,
  });

  final JourneyMascotMood mood;
  final double size;
  final double direction;
  final String? clip;
  final VoidCallback? onEnd;
  final OnboardingSceneBuilder? sceneBuilderOverride;

  @override
  State<JourneyTourMascot> createState() => JourneyTourMascotState();
}

class JourneyTourMascotState extends State<JourneyTourMascot> {
  final _playback = OnboardingRivePlaybackController();
  final _voice = CapiVoice();
  rive.File? _file;
  rive.Artboard? _artboard;
  CapiPainter? _painter;
  final _scene = GlobalKey();
  bool _blank = false;
  bool _loading = true;
  bool _stopped = false;

  double get _gesture => switch (widget.mood) {
    JourneyMascotMood.welcome => .85,
    JourneyMascotMood.explain => .55,
    JourneyMascotMood.action => 1.1,
    JourneyMascotMood.celebrate => 1.35,
  };

  @override
  void initState() {
    super.initState();
    if (widget.sceneBuilderOverride == null) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    try {
      final init = await rive.RiveNative.init();
      if (init is rive.RiveNativeInitFailed) {
        throw StateError('Rive indisponível');
      }
      if (!mounted) return;
      final file = await rive.File.asset(
        kJourneyMascotRiveAsset,
        riveFactory: rive.Factory.flutter,
      );
      if (!mounted) {
        file?.dispose();
        return;
      }
      _file = file;
      final artboard =
          file?.artboard('Capi - Direção Financeira') ?? file?.artboardAt(0);
      if (artboard == null) throw StateError('Capi indisponível');
      _artboard = artboard;
      _painter = CapiPainter(
        _voice,
        _gesture,
        widget.direction,
        MediaQuery.disableAnimationsOf(context),
      );
      setState(() {});
      unawaited(_checkFrame());
    } catch (e) {
      debugPrint('Capi: $e');
    } finally {
      _loading = false;
      if (mounted && !_stopped) _play();
    }
  }

  // Verifica a própria prancheta uma única vez, sem incluir o fundo do tour.
  Future<void> _checkFrame() async {
    try {
      for (final delay in [150, 400, 900]) {
        await Future<void>.delayed(Duration(milliseconds: delay));
        if (!mounted) return;
        await WidgetsBinding.instance.endOfFrame;
        final boundary = _scene.currentContext?.findRenderObject();
        if (boundary is! RenderRepaintBoundary ||
            !boundary.hasSize ||
            boundary.size.isEmpty) {
          return;
        }
        final frame = await boundary.toImage(
          pixelRatio: 40 / boundary.size.height,
        );
        try {
          final bytes = await frame.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (bytes == null || !mounted) return;
          var count = 0;
          for (var i = 3; i < bytes.lengthInBytes; i += 4) {
            if (bytes.getUint8(i) > 128) count++;
          }
          if (count > 80) {
            if (_blank) setState(() => _blank = false);
            return;
          }
          if (!_blank) setState(() => _blank = true);
        } finally {
          frame.dispose();
        }
      }
      debugPrint('Capi: prancheta transparente');
    } catch (error) {
      debugPrint('Capi: falha ao verificar quadro $error');
    }
  }

  void replay() => _play();

  void _play() {
    _stopped = false;
    if (_loading) return;
    final clip = widget.clip;
    if (clip == null) {
      stop();
      return;
    }
    unawaited(_voice.speak(clip, widget.onEnd));
  }

  void stop() {
    _stopped = true;
    _voice.stop();
  }

  @override
  void didUpdateWidget(JourneyTourMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _painter?.gesture = _gesture;
    _painter?.direction = widget.direction;
    if (widget.clip != oldWidget.clip && widget.sceneBuilderOverride == null) {
      _play();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final painter = _painter;
    if (painter != null) {
      painter.reduced = MediaQuery.disableAnimationsOf(context);
      painter.scheduleRepaint();
    }
  }

  @override
  void dispose() {
    _voice.dispose();
    _painter?.dispose();
    _artboard?.dispose();
    _file?.dispose();
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size * 452 / 516,
          height: widget.size,
          child:
              widget.sceneBuilderOverride?.call(context, _playback) ??
              Stack(
                fit: StackFit.expand,
                children: [
                  if (_painter != null)
                    RepaintBoundary(
                      key: _scene,
                      child: rive.RiveArtboardWidget(
                        artboard: _artboard!,
                        painter: _painter!,
                        drawOptimization: rive.DrawOptimization.alwaysDraw,
                      ),
                    ),
                  if (_painter == null || _blank)
                    Image.asset(
                      'assets/animations/capi.png',
                      fit: BoxFit.contain,
                    ),
                ],
              ),
        ),
        if (widget.sceneBuilderOverride == null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CapiAudioButton(voice: _voice),
              IconButton(
                tooltip: 'Ouvir novamente',
                onPressed: widget.clip == null ? null : _play,
                icon: const Icon(Icons.replay_rounded, size: 21),
              ),
            ],
          ),
      ],
    );
  }
}
