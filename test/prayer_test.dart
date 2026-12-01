import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/prayer/prayer_engine.dart';

String hm(DateTime utc, double tz) {
  final l = utc.add(Duration(minutes: (tz * 60).round()));
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

int mins(DateTime utc, double tz) {
  final l = utc.add(Duration(minutes: (tz * 60).round()));
  return l.hour * 60 + l.minute;
}

void main() {
  // Reference values: Aladhan API (api.aladhan.com) fetched 1 Dec 2026.
  void check(String name, double lat, double lng, double tz, DateTime d, String method, List<String> ref) {
    test('Matches reference: $name', () {
      final t = PrayerEngine.compute(
          date: d, lat: lat, lng: lng, tzHours: tz, settings: PrayerSettings(method: method));
      final got = t.all.map((x) => mins(x, tz)).toList();
      for (var k = 0; k < 6; k++) {
        final p = ref[k].split(':');
        final r = int.parse(p[0]) * 60 + int.parse(p[1]);
        expect((got[k] - r).abs() <= 2, true, reason: '$name #$k got ${hm(t.all[k], tz)} ref ${ref[k]}');
      }
    });
  }

  check('Cairo Egyptian', 30.0444, 31.2357, 2, DateTime(2026, 12, 1), 'egypt',
      ['05:01', '06:33', '11:44', '14:36', '16:55', '18:17']);
  check('Makkah Umm al-Qura', 21.4225, 39.8262, 3, DateTime(2026, 12, 1), 'makkah',
      ['05:21', '06:42', '12:10', '15:16', '17:37', '19:07']);
  check('Alexandria Egyptian summer DST', 31.2001, 29.9187, 3, DateTime(2026, 7, 15), 'egypt',
      ['04:22', '06:07', '13:06', '16:46', '20:06', '21:38']);
  check('London MWL equinox', 51.5074, -0.1278, 0, DateTime(2026, 3, 21), 'mwl',
      ['04:07', '06:01', '12:08', '15:25', '18:15', '20:02']);
  test('Makkah umm al qura', () {
    final t = PrayerEngine.compute(date: DateTime(2026, 12, 1), lat: 21.4225, lng: 39.8262, tzHours: 3,
        settings: const PrayerSettings(method: 'makkah'));
    // ignore: avoid_print
    print([for (final x in t.all) hm(x, 3)]);
    expect(mins(t.isha, 3) - mins(t.maghrib, 3), 90);
  });
  test('Qibla Cairo ~136deg, distance ~1230km', () {
    final q = PrayerEngine.qibla(30.0444, 31.2357);
    print('qibla $q'); expect((q - 136.14).abs() < 0.3, true);
    final d = PrayerEngine.distanceToKaaba(30.0444, 31.2357);
    print('dist $d'); expect(d > 1200 && d < 1300, true);
  });
  test('Hanafi asr later', () {
    final a = PrayerEngine.compute(date: DateTime(2026, 6, 1), lat: 30.0444, lng: 31.2357, tzHours: 3);
    final b = PrayerEngine.compute(date: DateTime(2026, 6, 1), lat: 30.0444, lng: 31.2357, tzHours: 3,
        settings: const PrayerSettings(hanafi: true));
    expect(b.asr.isAfter(a.asr), true);
  });
  test('High latitude Oslo summer stays finite', () {
    final t = PrayerEngine.compute(date: DateTime(2026, 6, 21), lat: 59.91, lng: 10.75, tzHours: 2,
        settings: const PrayerSettings(method: 'mwl', highLat: HighLat.angleBased));
    expect(t.fajr.isBefore(t.sunrise), true);
    expect(t.isha.isAfter(t.maghrib), true);
  });
  test('Offsets apply', () {
    final a = PrayerEngine.compute(date: DateTime(2026, 12, 1), lat: 30.0444, lng: 31.2357, tzHours: 2);
    final b = PrayerEngine.compute(date: DateTime(2026, 12, 1), lat: 30.0444, lng: 31.2357, tzHours: 2,
        settings: const PrayerSettings(offsets: [0, 0, 5, 0, 0, 0]));
    expect(b.dhuhr.difference(a.dhuhr).inMinutes, 5);
  });
}
