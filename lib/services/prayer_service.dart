import 'package:timezone/timezone.dart' as tz;
import '../core/settings.dart';
import '../prayer/prayer_engine.dart';

const prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const prayerNamesAr = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
const prayerNamesEn = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

/// The five obligatory prayers, as indices into the 6-entry DayTimes list.
const fiveIdx = [0, 2, 3, 4, 5];

/// One day of times plus the UTC offset of the selected time zone (so they can be shown
/// in the city's wall-clock time irrespective of the phone's own zone).
class PrayerDay {
  final DateTime date; // civil date in the target zone
  final DayTimes times;
  final double tzHours;
  const PrayerDay(this.date, this.times, this.tzHours);

  /// Wall-clock view (a UTC-flagged DateTime whose h:m are local to the target zone).
  DateTime wall(DateTime instant) => instant.toUtc().add(Duration(minutes: (tzHours * 60).round()));
  List<DateTime> get instants => times.all;
}

class PrayerService {

  /// UTC offset (hours) of the settings' zone on a civil date. Empty tzName = device zone.
  static double offsetFor(AppSettings s, DateTime civil) {
    if (s.tzName.isEmpty) {
      return DateTime(civil.year, civil.month, civil.day, 12).timeZoneOffset.inMinutes / 60.0;
    }
    try {
      final loc = tz.getLocation(s.tzName);
      return tz.TZDateTime(loc, civil.year, civil.month, civil.day, 12).timeZoneOffset.inMinutes / 60.0;
    } catch (_) {
      return DateTime(civil.year, civil.month, civil.day, 12).timeZoneOffset.inMinutes / 60.0;
    }
  }

  static double nowOffset(AppSettings s, DateTime nowUtc) {
    if (s.tzName.isEmpty) return nowUtc.toLocal().timeZoneOffset.inMinutes / 60.0;
    try {
      final loc = tz.getLocation(s.tzName);
      return tz.TZDateTime.from(nowUtc, loc).timeZoneOffset.inMinutes / 60.0;
    } catch (_) {
      return nowUtc.toLocal().timeZoneOffset.inMinutes / 60.0;
    }
  }

  /// Civil date "today" in the settings' zone.
  static DateTime todayCivil(AppSettings s, [DateTime? nowUtc]) {
    final n = (nowUtc ?? DateTime.now()).toUtc();
    final w = n.add(Duration(minutes: (nowOffset(s, n) * 60).round()));
    return DateTime(w.year, w.month, w.day);
  }

  static PrayerDay forDate(AppSettings s, DateTime civil) {
    final off = offsetFor(s, civil);
    final t = PrayerEngine.compute(
        date: DateTime(civil.year, civil.month, civil.day), lat: s.lat, lng: s.lng, tzHours: off,
        settings: s.prayerSettings);
    return PrayerDay(DateTime(civil.year, civil.month, civil.day), t, off);
  }

  static PrayerDay today(AppSettings s, [DateTime? nowUtc]) => forDate(s, todayCivil(s, nowUtc));
}

class NextPrayer {
  final int index; // 0..5 (never 1 = sunrise unless includeSunrise)
  final DateTime at; // instant
  final PrayerDay day;
  final int? currentIndex; // prayer currently in progress (or null before fajr)
  final DateTime? currentStart;
  const NextPrayer(this.index, this.at, this.day, this.currentIndex, this.currentStart);
}

NextPrayer computeNext(AppSettings s, DateTime nowUtc, {bool includeSunrise = false}) {
  final today = PrayerService.today(s, nowUtc);
  final civil = today.date;
  final cand = <(int, DateTime)>[];
  for (final i in [0, 1, 2, 3, 4, 5]) {
    if (i == 1 && !includeSunrise) continue;
    cand.add((i, today.times.all[i]));
  }
  final prevDay = PrayerService.forDate(s, civil.subtract(const Duration(days: 1)));
  final tomorrow = PrayerService.forDate(s, civil.add(const Duration(days: 1)));
  // current = last prayer (of five) that started before now
  int? curI;
  DateTime? curT;
  final all5 = [
    for (final i in fiveIdx) (i, prevDay.times.all[i]),
    for (final i in fiveIdx) (i, today.times.all[i]),
  ];
  for (final e in all5) {
    if (!e.$2.isAfter(nowUtc)) {
      curI = e.$1;
      curT = e.$2;
    }
  }
  for (final c in cand) {
    if (c.$2.isAfter(nowUtc)) return NextPrayer(c.$1, c.$2, today, curI, curT);
  }
  return NextPrayer(0, tomorrow.times.fajr, tomorrow, curI, curT);
}

String fmt12(DateTime wall, {bool ar = false}) {
  var h = wall.hour;
  final m = wall.minute.toString().padLeft(2, '0');
  final pm = h >= 12;
  h = h % 12;
  if (h == 0) h = 12;
  final suffix = ar ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  final s = '$h:$m $suffix';
  return ar ? toArabicDigits(s) : s;
}

String toArabicDigits(String s) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => d[int.parse(m[0]!)]);
}

String fmtDur(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours.toString().padLeft(2, '0');
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}
