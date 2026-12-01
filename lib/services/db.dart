import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database: tracker, bookmarks, history, adhkar progress, tasbih.
class DB {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _open();

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'mithan.db');
    return openDatabase(path, version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE prayer_log(day TEXT, prayer INTEGER, status INTEGER, PRIMARY KEY(day, prayer))');
      await d.execute('CREATE TABLE bookmarks(g INTEGER PRIMARY KEY, surah INTEGER, ayah INTEGER, ts INTEGER)');
      await d.execute('CREATE TABLE fav_surahs(surah INTEGER PRIMARY KEY)');
      await d.execute('CREATE TABLE read_history(id INTEGER PRIMARY KEY AUTOINCREMENT, surah INTEGER, ayah INTEGER, ts INTEGER)');
      await d.execute('CREATE TABLE adhkar_progress(day TEXT, item TEXT, count INTEGER, PRIMARY KEY(day, item))');
      await d.execute('CREATE TABLE adhkar_fav(item TEXT PRIMARY KEY)');
      await d.execute('CREATE TABLE tasbih_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT, name TEXT, count INTEGER, target INTEGER, ts INTEGER)');
      await d.execute('CREATE TABLE fasting(day TEXT PRIMARY KEY)');
      await d.execute('CREATE TABLE quran_daily(day TEXT PRIMARY KEY, ayahs INTEGER)');
      await d.execute('CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT)');
    });
  }

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ---- prayer tracker: status 0 none, 1 on time, 2 late, 3 missed
  static Future<Map<int, int>> prayerStatusFor(String day) async {
    final d = await db;
    final r = await d.query('prayer_log', where: 'day = ?', whereArgs: [day]);
    return {for (final e in r) e['prayer'] as int: e['status'] as int};
  }

  static Future<void> setPrayerStatus(String day, int prayer, int status) async {
    final d = await db;
    if (status == 0) {
      await d.delete('prayer_log', where: 'day = ? AND prayer = ?', whereArgs: [day, prayer]);
    } else {
      await d.insert('prayer_log', {'day': day, 'prayer': prayer, 'status': status},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Future<List<Map<String, Object?>>> prayerLogRange(String from, String to) async {
    final d = await db;
    return d.query('prayer_log', where: 'day >= ? AND day <= ?', whereArgs: [from, to]);
  }

  static Future<void> clearTracker() async => (await db).delete('prayer_log');

  // ---- bookmarks
  static Future<List<Map<String, Object?>>> bookmarks() async =>
      (await db).query('bookmarks', orderBy: 'ts DESC');
  static Future<bool> isBookmarked(int g) async =>
      (await (await db).query('bookmarks', where: 'g = ?', whereArgs: [g])).isNotEmpty;
  static Future<bool> toggleBookmark(int g, int surah, int ayah) async {
    final d = await db;
    if (await isBookmarked(g)) {
      await d.delete('bookmarks', where: 'g = ?', whereArgs: [g]);
      return false;
    }
    await d.insert('bookmarks', {'g': g, 'surah': surah, 'ayah': ayah, 'ts': DateTime.now().millisecondsSinceEpoch});
    return true;
  }

  static Future<Set<int>> bookmarkedSet() async =>
      (await bookmarks()).map((e) => e['g'] as int).toSet();

  static Future<Set<int>> favSurahs() async =>
      (await (await db).query('fav_surahs')).map((e) => e['surah'] as int).toSet();
  static Future<void> toggleFavSurah(int s) async {
    final d = await db;
    final r = await d.query('fav_surahs', where: 'surah = ?', whereArgs: [s]);
    if (r.isEmpty) {
      await d.insert('fav_surahs', {'surah': s});
    } else {
      await d.delete('fav_surahs', where: 'surah = ?', whereArgs: [s]);
    }
  }

  static Future<void> addHistory(int surah, int ayah) async {
    final d = await db;
    await d.insert('read_history', {'surah': surah, 'ayah': ayah, 'ts': DateTime.now().millisecondsSinceEpoch});
    await d.rawDelete('DELETE FROM read_history WHERE id NOT IN (SELECT id FROM read_history ORDER BY id DESC LIMIT 200)');
  }

  static Future<List<Map<String, Object?>>> history() async =>
      (await db).query('read_history', orderBy: 'id DESC', limit: 60);
  static Future<void> clearHistory() async => (await db).delete('read_history');

  static Future<int> quranToday(String day) async {
    final r = await (await db).query('quran_daily', where: 'day = ?', whereArgs: [day]);
    return r.isEmpty ? 0 : r.first['ayahs'] as int;
  }

  static Future<void> addQuranAyahs(String day, int n) async {
    final d = await db;
    final cur = await quranToday(day);
    await d.insert('quran_daily', {'day': day, 'ayahs': cur + n}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- adhkar
  static Future<Map<String, int>> adhkarProgress(String day) async {
    final r = await (await db).query('adhkar_progress', where: 'day = ?', whereArgs: [day]);
    return {for (final e in r) e['item'] as String: e['count'] as int};
  }

  static Future<void> setAdhkarCount(String day, String item, int count) async {
    final d = await db;
    if (count <= 0) {
      await d.delete('adhkar_progress', where: 'day = ? AND item = ?', whereArgs: [day, item]);
    } else {
      await d.insert('adhkar_progress', {'day': day, 'item': item, 'count': count},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Future<Set<String>> adhkarFavs() async =>
      (await (await db).query('adhkar_fav')).map((e) => e['item'] as String).toSet();
  static Future<void> toggleAdhkarFav(String item) async {
    final d = await db;
    final r = await d.query('adhkar_fav', where: 'item = ?', whereArgs: [item]);
    if (r.isEmpty) {
      await d.insert('adhkar_fav', {'item': item});
    } else {
      await d.delete('adhkar_fav', where: 'item = ?', whereArgs: [item]);
    }
  }

  // ---- tasbih
  static Future<void> addTasbihSession(String day, String name, int count, int target) async {
    if (count <= 0) return;
    await (await db).insert('tasbih_sessions',
        {'day': day, 'name': name, 'count': count, 'target': target, 'ts': DateTime.now().millisecondsSinceEpoch});
  }

  static Future<List<Map<String, Object?>>> tasbihSessions({int limit = 50}) async =>
      (await db).query('tasbih_sessions', orderBy: 'id DESC', limit: limit);

  static Future<List<Map<String, Object?>>> tasbihDaily(String from) async => (await db).rawQuery(
      'SELECT day, SUM(count) AS total FROM tasbih_sessions WHERE day >= ? GROUP BY day ORDER BY day', [from]);

  // ---- fasting
  static Future<Set<String>> fastingDays() async =>
      (await (await db).query('fasting')).map((e) => e['day'] as String).toSet();
  static Future<bool> toggleFasting(String day) async {
    final d = await db;
    final r = await d.query('fasting', where: 'day = ?', whereArgs: [day]);
    if (r.isEmpty) {
      await d.insert('fasting', {'day': day});
      return true;
    }
    await d.delete('fasting', where: 'day = ?', whereArgs: [day]);
    return false;
  }

  // ---- kv
  static Future<String?> getKv(String k) async {
    final r = await (await db).query('kv', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String;
  }

  static Future<void> setKv(String k, String v) async =>
      (await db).insert('kv', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);

  // ---- backup / restore (JSON)
  static Future<String> exportAll() async {
    final d = await db;
    final out = <String, dynamic>{'version': 1};
    for (final t in ['prayer_log', 'bookmarks', 'fav_surahs', 'read_history', 'adhkar_progress', 'adhkar_fav',
      'tasbih_sessions', 'fasting', 'quran_daily', 'kv']) {
      out[t] = await d.query(t);
    }
    return jsonEncode(out);
  }

  static Future<void> importAll(String json) async {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final d = await db;
    await d.transaction((txn) async {
      for (final t in ['prayer_log', 'bookmarks', 'fav_surahs', 'read_history', 'adhkar_progress', 'adhkar_fav',
        'tasbih_sessions', 'fasting', 'quran_daily', 'kv']) {
        final rows = data[t];
        if (rows is! List) continue;
        await txn.delete(t);
        for (final r in rows) {
          await txn.insert(t, Map<String, Object?>.from(r), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }
}
