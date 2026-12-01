import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'audio_loader.dart';
import 'package:path_provider/path_provider.dart';
import 'data_repo.dart';

class Reciter {
  final String id, ar, en;
  const Reciter(this.id, this.ar, this.en);
}

const reciters = [
  Reciter('ar.alafasy', 'مشاري العفاسي', 'Mishary Alafasy'),
  Reciter('ar.husary', 'محمود خليل الحصري', 'Mahmoud Khalil Al-Husary'),
  Reciter('ar.minshawi', 'محمد صديق المنشاوي', 'Mohamed Siddiq Al-Minshawi'),
  Reciter('ar.mahermuaiqly', 'ماهر المعيقلي', 'Maher Al-Muaiqly'),
  Reciter('ar.hudhaify', 'علي الحذيفي', 'Ali Al-Hudhaify'),
  Reciter('ar.muhammadayyoub', 'محمد أيوب', 'Muhammad Ayyoub'),
  Reciter('ar.shaatree', 'أبو بكر الشاطري', 'Abu Bakr Al-Shatri'),
];

class QuranAudio {
  static final AudioPlayer player = AppAudio.player;
  static int? currentSurah;

  static Future<Directory> _dir(String reciter) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/quran_audio/$reciter');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static String url(String reciter, int g) => 'https://cdn.islamic.network/quran/audio/128/$reciter/$g.mp3';

  static Future<bool> isDownloaded(String reciter, int surah) async {
    final info = QuranRepo.info(surah);
    final d = await _dir(reciter);
    for (var i = 0; i < info.count; i++) {
      if (!await File('${d.path}/${info.startGlobal + i}.mp3').exists()) return false;
    }
    return true;
  }

  /// Downloads a whole surah for offline listening. [onProgress] gets 0..1.
  static Future<bool> download(String reciter, int surah, void Function(double) onProgress) async {
    final info = QuranRepo.info(surah);
    final d = await _dir(reciter);
    try {
      for (var i = 0; i < info.count; i++) {
        final g = info.startGlobal + i;
        final f = File('${d.path}/$g.mp3');
        if (!await f.exists()) {
          final r = await http.get(Uri.parse(url(reciter, g))).timeout(const Duration(seconds: 40));
          if (r.statusCode != 200) return false;
          await f.writeAsBytes(r.bodyBytes);
        }
        onProgress((i + 1) / info.count);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> deleteDownload(String reciter, int surah) async {
    final info = QuranRepo.info(surah);
    final d = await _dir(reciter);
    for (var i = 0; i < info.count; i++) {
      final f = File('${d.path}/${info.startGlobal + i}.mp3');
      if (await f.exists()) await f.delete();
    }
  }

  /// Plays a surah from [fromAyah] as a gapless playlist (local file when downloaded).
  static Future<void> playSurah(String reciter, int surah, {int fromAyah = 1, double speed = 1.0, double volume = 1}) async {
    final info = QuranRepo.info(surah);
    final d = await _dir(reciter);
    final rec = reciters.firstWhere((r) => r.id == reciter, orElse: () => reciters.first);
    final sources = <AudioSource>[];
    for (var a = 1; a <= info.count; a++) {
      final g = info.startGlobal + a - 1;
      final tag = MediaItem(id: '$reciter-$g', title: '${info.ar} - ${a}', album: 'صدقة', artist: rec.ar);
      final f = File('${d.path}/$g.mp3');
      sources.add(await f.exists() ? AudioSource.file(f.path, tag: tag) : AudioSource.uri(Uri.parse(url(reciter, g)), tag: tag));
    }
    currentSurah = surah;
    await player.setAudioSources(sources, initialIndex: fromAyah - 1);
    await player.setSpeed(speed);
    await player.setVolume(volume);
    player.play();
  }

  static Future<void> stop() async {
    await player.stop();
    currentSurah = null;
  }
}
