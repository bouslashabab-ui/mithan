import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SurahInfo {
  final int n, count, startGlobal;
  final String ar, en, meaning, type;
  SurahInfo(this.n, this.ar, this.en, this.meaning, this.type, this.count, this.startGlobal);
}

class Ayah {
  final int n, g, juz;
  final String text, tr, tf;
  final bool sajda;
  Ayah(this.n, this.g, this.juz, this.text, this.tr, this.tf, this.sajda);
}

class SurahData {
  final SurahInfo info;
  final List<Ayah> ayahs;
  SurahData(this.info, this.ayahs);
}

class JuzStart {
  final int juz, surah, ayah;
  JuzStart(this.juz, this.surah, this.ayah);
}

class QuranRepo {
  static List<SurahInfo>? _surahs;
  static List<JuzStart>? _juz;
  static final Map<int, SurahData> _cache = {};

  static Future<void> loadIndex() async {
    if (_surahs != null) return;
    final j = jsonDecode(await rootBundle.loadString('assets/quran/index.json'));
    _surahs = [
      for (final s in j['surahs'])
        SurahInfo(s['n'], s['ar'], s['en'], s['enMeaning'] ?? '', s['type'] ?? '', s['count'], s['startGlobal'])
    ];
    final jz = j['juz'];
    _juz = [];
    if (jz is List) {
      for (final e in jz) {
        if (e is Map) {
          _juz!.add(JuzStart(e['n'], e['startSurah'], e['startAyah']));
        }
      }
    }
  }

  static List<SurahInfo> get surahs => _surahs ?? const [];
  static List<JuzStart> get juz => _juz ?? const [];
  static SurahInfo info(int n) => surahs[n - 1];

  static Future<SurahData> surah(int n) async {
    await loadIndex();
    final hit = _cache[n];
    if (hit != null) return hit;
    final j = jsonDecode(await rootBundle.loadString('assets/quran/surah_${n.toString().padLeft(3, '0')}.json'));
    final d = SurahData(info(n), [
      for (final a in j['ayahs'])
        Ayah(a['n'], a['g'], a['j'] ?? 1, (a['t'] ?? '').toString().replaceAll('\uFEFF', ''), a['tr'] ?? '', a['tf'] ?? '', a['sj'] == true)
    ]);
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    _cache[n] = d;
    return d;
  }

  /// Surah + ayah for a global ayah number (1..6236).
  static (int, int) fromGlobal(int g) {
    for (final s in surahs.reversed) {
      if (g >= s.startGlobal) return (s.n, g - s.startGlobal + 1);
    }
    return (1, 1);
  }

  static int toGlobal(int surah, int ayah) => info(surah).startGlobal + ayah - 1;
}

class Zikr {
  final String id, text, ref;
  final int count;
  final String? note;
  Zikr(this.id, this.text, this.count, this.ref, this.note);
}

class Chapter {
  final String id, title, bucket;
  final List<Zikr> items;
  Chapter(this.id, this.title, this.items, [this.bucket = '']);
}

class Bucket {
  final String id, ar, en;
  Bucket(this.id, this.ar, this.en);
}

class AdhkarData {
  final List<Chapter> chapters;
  final Chapter quranic;
  final List<Bucket> buckets;
  AdhkarData(this.chapters, this.quranic, this.buckets);
}

Chapter _chapter(Map c) => Chapter('${c['id']}', c['title'] ?? '', [
      for (final i in (c['items'] as List))
        Zikr('${i['id']}', i['text'] ?? '', (i['count'] ?? 1) as int, i['ref'] ?? '', i['note'])
    ], '${c['bucket'] ?? ''}');

Future<AdhkarData> loadAdhkar() async {
  final j = jsonDecode(await rootBundle.loadString('assets/adhkar/adhkar.json'));
  final bl = [for (final b in j['buckets']) Bucket(b['id'], b['ar'], b['en'])];
  return AdhkarData([for (final c in j['chapters']) _chapter(c)], _chapter(j['quranic']), bl);
}

final adhkarProvider = FutureProvider<AdhkarData>((ref) => loadAdhkar());
final quranIndexProvider = FutureProvider<List<SurahInfo>>((ref) async {
  await QuranRepo.loadIndex();
  return QuranRepo.surahs;
});

final nowProvider = StreamProvider<DateTime>((ref) async* {
  while (true) {
    yield DateTime.now().toUtc();
    await Future.delayed(const Duration(seconds: 1));
  }
});
