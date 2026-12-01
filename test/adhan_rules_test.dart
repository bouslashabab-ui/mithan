import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/services/notification_service.dart';

void main() {
  test('Fajr phrase only in Fajr voices', () {
    // Verified by speech-to-text on the bundled recordings: only these two contain "as-salatu khayrun minan-nawm".
    expect([for (final a in adhanSounds) if (a.fajr) a.id], ['alafasy', 'makkah_fajr_khoja']);
  });
  test('effective voice per prayer', () {
    expect(effectiveAdhan(0, 'alafasy').id, 'alafasy');
    for (var k = 1; k < 5; k++) {
      expect(effectiveAdhan(k, 'alafasy').id, 'alafasy_reg'); // default no longer plays the Fajr adhan at Dhuhr..Isha
      expect(effectiveAdhan(k, 'makkah_fajr_khoja').id, 'alafasy_reg');
      expect(effectiveAdhan(k, 'qatami').id, 'qatami');
      expect(adhanVoicesFor(k).any((a) => a.fajr), false);
    }
    expect(effectiveAdhan(0, 'qatami').id, 'alafasy');
    expect(adhanVoicesFor(0).map((a) => a.id), ['alafasy', 'makkah_fajr_khoja']);
  });
  test('every voice has a unique raw resource name', () {
    expect(adhanSounds.map((a) => a.raw).toSet().length, adhanSounds.length);
  });
}
