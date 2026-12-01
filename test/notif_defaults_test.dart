import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/core/settings.dart';

void main() {
  test('defaults: 10 min before, iqama 5 after', () {
    const p = PrayerNotif();
    expect(p.before, 10);
    expect(p.iqama, 5);
  });
  test('legacy saved settings (before=0, no iqama key) migrate to 10/5', () {
    final p = PrayerNotif.fromJson({'a': true, 's': 'alafasy', 'b': 0, 'm': 'adhan', 'r': 0});
    expect(p.before, 10);
    expect(p.iqama, 5);
  });
  test('new saved settings keep user choice incl. off', () {
    final p = PrayerNotif.fromJson({'a': true, 'b': 0, 'q': 0, 'm': 'adhan', 'r': 0});
    expect(p.before, 0);
    expect(p.iqama, 0);
    expect(PrayerNotif.fromJson(p.copyWith(before: 15, iqama: 10).toJson()).before, 15);
  });
}
