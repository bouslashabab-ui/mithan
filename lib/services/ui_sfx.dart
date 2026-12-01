import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'audio_loader.dart';

/// Tiny preloaded UI interaction sounds (self-generated, bundled in assets/audio).
class UISfx {
  static final Map<String, AudioPlayer> _players = {};
  static bool enabled = true;
  static bool _ready = false;

  static Future<void> init() async {
    if (kIsWeb || _ready) return;
    _ready = true;
    for (final n in ['ui_tap', 'ui_swoosh', 'ui_toggle', 'ui_success']) {
      final p = AudioPlayer();
      try {
        await p.setAudioSource(await assetFileSource('assets/audio/$n.mp3'));
        await p.setVolume(0.5);
        _players[n] = p;
      } catch (_) {}
    }
  }

  static void play(String name) {
    if (!enabled) return;
    final p = _players[name];
    if (p == null) return;
    try {
      p.seek(Duration.zero).then((_) => p.play());
    } catch (_) {}
  }

  static void tap() => play('ui_tap');
  static void swoosh() => play('ui_swoosh');
  static void toggle() => play('ui_toggle');
  static void success() => play('ui_success');
}
