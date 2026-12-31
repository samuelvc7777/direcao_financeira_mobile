import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart' as rive;
import 'capi_voice.dart';

/// Cada canal amostra uma pose da prancheta, sem avançar o loop de fala antigo.
final class CapiPainter extends rive.BasicArtboardPainter {
  CapiPainter(this.voice, this.gesture, this.direction, this.reduced)
    : super(fit: rive.Fit.contain, alignment: Alignment.center);

  final CapiVoice voice;
  double gesture;
  double direction;
  bool reduced;
  final _poses = <String, rive.Animation>{};
  double _clock = 0;
  double _accent = 0;
  double _blink = -1;
  double _nextBlink = 1.8;
  double _gaze = .45;
  double _mouth = 0;
  double _shape = .5;
  final _random = math.Random();

  @override
  void artboardChanged(rive.Artboard artboard) {
    super.artboardChanged(artboard);
    for (final pose in _poses.values) {
      pose.dispose();
    }
    _poses.clear();
    for (final name in const [
      'Respirar',
      'AbrirBoca',
      'FormatoBoca',
      'Piscar',
      'Olhar',
      'Gesto',
      'Enfase',
    ]) {
      final animation = artboard.animationNamed(name);
      if (animation != null) _poses[name] = animation;
    }
    advance(0);
  }

  void _apply(String name, double time) {
    final animation = _poses[name];
    if (animation == null) return;
    animation.time = time.clamp(0.0, animation.duration);
    animation.apply();
  }

  @override
  bool advance(double elapsedSeconds) {
    final dt = elapsedSeconds.clamp(0.0, .08);
    _clock += dt;
    final opening = reduced ? 0.0 : voice.sample(0);
    final stress = reduced ? 0.0 : voice.sample(2);
    _mouth += (opening - _mouth) * (1 - math.exp(-dt * 43));
    _shape +=
        ((opening > .04 ? voice.sample(1) : .5) - _shape) *
        (1 - math.exp(-dt * 26));
    _accent +=
        (stress - _accent) * (1 - math.exp(-dt * (stress > _accent ? 10 : 4)));
    if (_clock > _nextBlink && (opening < .08 || _clock > _nextBlink + .8)) {
      _blink = _clock;
      _nextBlink = _clock + 2.2 + _random.nextDouble() * 3.7;
    }
    final since = _clock - _blink;
    final eyelid = since < .065 ? since / .065 : 1 - (since - .065) / .115;
    // O olhar inicia o gesto antes do braço e volta ao usuário na pausa.
    final cue = (_clock + .15) % 5.6;
    final attention = (math.min(
      (cue - .42) / .32,
      (3.2 - cue) / .68,
    )).clamp(0.0, 1.0);
    final point = (math.min(
      (cue - .62) / .62,
      (3.6 - cue) / .95,
    )).clamp(0.0, 1.0);
    final reach = point * (direction == 0 ? .45 : 1);
    _gaze += ((.39 + .56 * attention) - _gaze) * (1 - math.exp(-dt * 16));

    _apply('Respirar', reduced ? 0 : _clock % 6);
    _apply('AbrirBoca', reduced ? 0 : _mouth);
    _apply('FormatoBoca', reduced ? .5 : _shape);
    _apply('Piscar', reduced ? 0 : eyelid);
    _apply('Olhar', reduced ? .5 : _gaze);
    _apply(
      'Enfase',
      reduced
          ? .5
          : .43 +
                .11 * math.sin(_clock * 2.4) +
                .48 * _accent +
                direction * .12 * attention,
    );
    _apply(
      'Gesto',
      reduced
          ? .6
          : .29 +
                gesture * (.32 + .18 * reach - direction * .3 * reach) +
                .28 * _accent,
    );
    super.advance(0);
    return !reduced;
  }

  @override
  void dispose() {
    for (final pose in _poses.values) {
      pose.dispose();
    }
    _poses.clear();
    super.dispose();
  }
}
