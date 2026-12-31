import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// Uma fala por tela. O relógio do player é a referência dos gestos faciais.
class CapiVoice with WidgetsBindingObserver {
  CapiVoice() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final muted = ValueNotifier(false);
  final _player = AudioPlayer();
  Uint8List _frames = Uint8List(0);
  bool _disposed = false;
  bool _background = false;
  int _generation = 0;
  bool _ready = false;
  bool _resume = false;

  double sample(int channel) {
    if (!_ready ||
        !_player.playing ||
        _player.processingState != ProcessingState.ready)
      return 0;
    final index = (_player.position.inMilliseconds ~/ 20) * 3 + channel;
    return index >= 0 && index < _frames.length ? _frames[index] / 255 : 0;
  }

  Future<void> speak(String clip, VoidCallback? onEnd) async {
    final generation = ++_generation;
    _ready = false;
    try {
      await _player.stop();
      if (_disposed || generation != _generation) return;
      final path = 'assets/audio/capi/$clip';
      final cues = await rootBundle.load('$path.bin');
      if (_disposed || generation != _generation) return;
      _frames = Uint8List.sublistView(cues);
      await _player.setAsset('$path.mp3');
      if (_disposed || generation != _generation) return;
      await _player.setVolume(muted.value ? 0 : 1);
      if (_disposed || generation != _generation) return;
      _ready = true;
      if (_background) {
        _resume = true;
      } else {
        unawaited(_player.play());
      }
      await _player.processingStateStream.firstWhere(
        (state) =>
            state == ProcessingState.completed || state == ProcessingState.idle,
      );
      if (_disposed ||
          generation != _generation ||
          _player.processingState != ProcessingState.completed)
        return;
      _ready = false;
      onEnd?.call();
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _ready = false;
      debugPrint('Capi: falha na fala $clip: $error');
      await Future<void>.delayed(const Duration(seconds: 6));
      if (!_disposed && generation == _generation) onEnd?.call();
    }
  }

  void toggle() {
    muted.value = !muted.value;
    unawaited(_player.setVolume(muted.value ? 0 : 1));
  }

  void stop() {
    _generation++;
    _ready = false;
    _resume = false;
    unawaited(_player.stop());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _background = state != AppLifecycleState.resumed;
    if (_background && _player.playing) {
      _resume = _ready;
      unawaited(_player.pause());
    } else if (!_background && _resume && _ready) {
      _resume = false;
      unawaited(_player.play());
    }
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_player.dispose());
  }
}

class CapiAudioButton extends StatelessWidget {
  const CapiAudioButton({super.key, required this.voice});
  final CapiVoice voice;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: CapiVoice.muted,
    builder: (_, muted, _) => IconButton(
      tooltip: muted ? 'Ativar voz da Capi' : 'Silenciar a Capi',
      onPressed: voice.toggle,
      icon: Icon(
        muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
        size: 21,
      ),
    ),
  );
}
