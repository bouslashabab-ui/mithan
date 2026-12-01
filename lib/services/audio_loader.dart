import 'dart:io';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Loads a bundled audio asset via a temp file. AudioSource.asset('asset:///')
/// fails on some devices/engines (background audio service); a plain file URI
/// always decodes. rootBundle errors surface the real cause to the caller.
Future<AudioSource> assetFileSource(String asset) async {
  final bd = await rootBundle.load(asset);
  final f = File('${(await getTemporaryDirectory()).path}/${asset.split('/').last}');
  await f.writeAsBytes(bd.buffer.asUint8List());
  return AudioSource.file(f.path);
}

/// just_audio_background supports ONE player instance app-wide.
/// Every just_audio consumer must use this shared player.
class AppAudio {
  static final AudioPlayer player = AudioPlayer();
}
