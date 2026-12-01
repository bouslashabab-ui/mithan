import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/data/cities.dart';
import 'package:mithan/prayer/auto_setup.dart';
import 'package:mithan/prayer/prayer_engine.dart';

void main() {
  test('listed cities map to the right method', () {
    String m(String id) { final c = cities.firstWhere((x) => x.id == id); return autoSetupFor(id, c.lat, c.lng).method; }
    expect(m('cairo'), 'egypt');
    for (final c in cities) {
      final a = autoSetupFor(c.id, c.lat, c.lng);
      expect(calcMethods.any((x) => x.id == a.method), true, reason: c.id);
    }
  });
  test('country rules', () {
    AutoSetup by(String cc) { final c = cities.firstWhere((x) => x.country == cc); return autoSetupFor(c.id, c.lat, c.lng); }
    expect(by('SA').method, 'makkah');
    expect(by('TR').method, 'turkey');
    expect(by('PK').hanafi, true);
    expect(by('US').method, 'isna');
    expect(by('GB').method, 'mwl');
    expect(by('KW').method, 'kuwait');
  });
  test('GPS: nearest city, high latitude, approx flag', () {
    final a = autoSetupFor('gps', 30.1, 31.3); // Cairo area
    expect(a.method, 'egypt'); expect(a.approx, false); expect(a.highLat, 1);
    final o = autoSetupFor('gps', 60.0, 10.7); // Oslo area
    expect(o.highLat, 3);
    final far = autoSetupFor('gps', -54.8, -68.3); // Ushuaia
    expect(far.approx, true);
  });
}
