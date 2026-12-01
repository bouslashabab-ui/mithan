import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Tiny UI interaction sounds (self-generated, bundled in assets/audio).
/// Uses audioplayers (own native stack) because just_audio_background allows
/// only one player instance, which belongs to AppAudio.
class UISfx {
  static AudioPlayer? _p;
  static bool enabled = true;
  static bool _ready = false;

  static Future<void> init() async {
    if (kIsWeb || _ready) return;
    _ready = true;
    try {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      // Never take audio focus: a button click must not interrupt the adhan or the Quran.
      await p.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      _p = p;
    } catch (_) {}
  }

  static void play(String name) {
    if (!enabled) return;
    final p = _p;
    if (p == null) return;
    try {
      p.stop();
      p.play(AssetSource('audio/$name.mp3'), volume: 0.5);
    } catch (_) {}
  }

  static void tap() => play('ui_tap');
  static void swoosh() => play('ui_swoosh');
  static void toggle() => play('ui_toggle');
  static void success() => play('ui_success');
}
