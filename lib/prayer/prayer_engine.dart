import 'dart:math' as math;

/// Calculation method definition. Angles in degrees.
class CalcMethod {
  final String id;
  final String nameAr;
  final String nameEn;
  final double fajr;
  final double isha; // angle, ignored if ishaMinutes != null
  final double? ishaMinutes; // minutes after maghrib
  final double maghribMinutes; // minutes after sunset
  const CalcMethod(this.id, this.nameAr, this.nameEn, this.fajr, this.isha,
      {this.ishaMinutes, this.maghribMinutes = 0});
}

const List<CalcMethod> calcMethods = [
  CalcMethod('egypt', 'الهيئة المصرية العامة للمساحة', 'Egyptian General Authority of Survey', 19.5, 17.5),
  CalcMethod('mwl', 'رابطة العالم الإسلامي', 'Muslim World League', 18, 17),
  CalcMethod('makkah', 'أم القرى', 'Umm Al-Qura', 18.5, 0, ishaMinutes: 90),
  CalcMethod('isna', 'أمريكا الشمالية (ISNA)', 'Islamic Society of North America', 15, 15),
  CalcMethod('karachi', 'جامعة العلوم الإسلامية بكراتشي', 'Univ. of Islamic Sciences, Karachi', 18, 18),
  CalcMethod('tehran', 'معهد الجيوفيزياء طهران', 'Institute of Geophysics, Tehran', 17.7, 14, maghribMinutes: 4.5),
  CalcMethod('gulf', 'منطقة الخليج', 'Gulf Region', 19.5, 0, ishaMinutes: 90),
  CalcMethod('kuwait', 'الكويت', 'Kuwait', 18, 17.5),
  CalcMethod('qatar', 'قطر', 'Qatar', 18, 0, ishaMinutes: 90),
  CalcMethod('singapore', 'سنغافورة', 'Singapore', 20, 18),
  CalcMethod('turkey', 'رئاسة الشؤون الدينية - تركيا', 'Diyanet, Turkey', 18, 17),
  CalcMethod('uae', 'الإمارات', 'UAE', 18.2, 18.2),
];

CalcMethod methodById(String id) =>
    calcMethods.firstWhere((m) => m.id == id, orElse: () => calcMethods.first);

enum HighLat { none, nightMiddle, oneSeventh, angleBased }

class PrayerSettings {
  final String method;
  final bool hanafi;
  final HighLat highLat;
  /// minute offsets for fajr, sunrise, dhuhr, asr, maghrib, isha
  final List<int> offsets;
  const PrayerSettings({
    this.method = 'egypt',
    this.hanafi = false,
    this.highLat = HighLat.nightMiddle,
    this.offsets = const [0, 0, 0, 0, 0, 0],
  });
}

class DayTimes {
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;
  const DayTimes(this.fajr, this.sunrise, this.dhuhr, this.asr, this.maghrib, this.isha);
  List<DateTime> get all => [fajr, sunrise, dhuhr, asr, maghrib, isha];
  DateTime get midnight {
    final nextFajr = fajr.add(const Duration(days: 1));
    return maghrib.add(Duration(milliseconds: nextFajr.difference(maghrib).inMilliseconds ~/ 2));
  }
}

double _d2r(double d) => d * math.pi / 180;
double _r2d(double r) => r * 180 / math.pi;
double _fix(double a, double b) {
  a = a - b * (a / b).floorToDouble();
  return a < 0 ? a + b : a;
}
double _sin(double d) => math.sin(_d2r(d));
double _cos(double d) => math.cos(_d2r(d));
double _tan(double d) => math.tan(_d2r(d));
double _arcsin(double x) => _r2d(math.asin(x));
double _arccos(double x) => _r2d(math.acos(x));
double _arctan2(double y, double x) => _r2d(math.atan2(y, x));
double _arccot(double x) => _r2d(math.atan(1 / x));

class PrayerEngine {
  static double julian(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() + d + b - 1524.5;
  }

  static (double decl, double eqt) sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _arctan2(_cos(e) * _sin(l), _cos(l)) / 15;
    final eqt = q / 15 - _fix(ra, 24);
    final decl = _arcsin(_sin(e) * _sin(l));
    return (decl, eqt);
  }

  /// Computes times for the civil date [date] at [lat],[lng] with [tzHours] offset from UTC
  /// (including DST, for that date). Returned DateTimes are local wall times built with
  /// `DateTime(...)` in the device zone only if tz matches; to stay zone independent they are
  /// created as UTC instants that equal the correct moment.
  static DayTimes compute({
    required DateTime date,
    required double lat,
    required double lng,
    required double tzHours,
    PrayerSettings settings = const PrayerSettings(),
    double elevation = 0,
  }) {
    final m = methodById(settings.method);
    final jd = julian(date.year, date.month, date.day) - lng / (15 * 24);

    double midDay(double t) {
      final eqt = sunPosition(jd + t).$2;
      return _fix(12 - eqt, 24);
    }

    double angleTime(double angle, double t, {bool ccw = false}) {
      final decl = sunPosition(jd + t).$1;
      final noon = midDay(t);
      final v = (-_sin(angle) - _sin(decl) * _sin(lat)) / (_cos(decl) * _cos(lat));
      if (v.isNaN || v > 1 || v < -1) return double.nan;
      final tt = _arccos(v) / 15;
      return noon + (ccw ? -tt : tt);
    }

    double riseSetAngle() => 0.833 + 0.0347 * math.sqrt(elevation < 0 ? 0 : elevation);

    // iterate for accuracy
    var t = [5.0, 5.0, 12.0, 13.0, 18.0, 18.0].map((h) => h / 24).toList();
    List<double> raw = List.filled(6, 0);
    for (var iter = 0; iter < 2; iter++) {
      final fajrAngleT = angleTime(m.fajr, t[0], ccw: true);
      final sunrise = angleTime(riseSetAngle(), t[1], ccw: true);
      final dhuhr = midDay(t[2]);
      final decl = sunPosition(jd + t[3]).$1;
      final asrFactor = settings.hanafi ? 2.0 : 1.0;
      final asrAngle = -_arccot(asrFactor + _tan((lat - decl).abs()));
      final asr = angleTime(asrAngle, t[3]);
      final sunset = angleTime(riseSetAngle(), t[4]);
      var maghrib = sunset;
      if (m.maghribMinutes > 0) maghrib = sunset + m.maghribMinutes / 60;
      double isha = m.ishaMinutes != null
          ? maghrib + m.ishaMinutes! / 60
          : angleTime(m.isha, t[5]);
      raw = [fajrAngleT, sunrise, dhuhr, asr, maghrib, isha];
      t = raw.map((h) => (h.isNaN ? 12 : h) / 24).toList();
    }

    // high latitude adjustments
    var times = raw.toList();
    final sunrise = times[1], sunset = times[4];
    if (!sunrise.isNaN && !sunset.isNaN || settings.highLat != HighLat.none) {
      final night = _fix(times[1] - times[4], 24); // sunset -> sunrise
      double portion(double angle) {
        switch (settings.highLat) {
          case HighLat.oneSeventh:
            return 1 / 7;
          case HighLat.angleBased:
            return angle / 60;
          default:
            return 0.5;
        }
      }
      if (settings.highLat != HighLat.none && !night.isNaN) {
        final fN = portion(m.fajr) * night;
        final fajrDiff = _fix(times[1] - times[0], 24);
        if (times[0].isNaN || fajrDiff > fN) times[0] = times[1] - fN;
        if (m.ishaMinutes == null) {
          final iN = portion(m.isha) * night;
          final ishaDiff = _fix(times[5] - times[4], 24);
          if (times[5].isNaN || ishaDiff > iN) times[5] = times[4] + iN;
        }
      }
    }

    final tzFix = tzHours - lng / 15;
    DateTime toDt(double h, int off) {
      final hh = h.isNaN ? 12.0 : h;
      final local = _fix(hh + tzFix, 24);
      final dayShift = ((hh + tzFix) / 24).floor();
      final totalMin = (local * 60 + off).round();
      final base = DateTime.utc(date.year, date.month, date.day).add(Duration(days: dayShift));
      // wall-clock time in target zone expressed as UTC minus offset => true instant
      return base.add(Duration(minutes: totalMin)).subtract(Duration(minutes: (tzHours * 60).round()));
    }

    final o = settings.offsets;
    // dhuhr gets +1 minute safety like many apps? keep exact + user offset
    return DayTimes(
      toDt(times[0], o[0]),
      toDt(times[1], o[1]),
      toDt(times[2], o[2]),
      toDt(times[3], o[3]),
      toDt(times[4], o[4]),
      toDt(times[5], o[5]),
    );
  }

  /// Qibla bearing from true north in degrees (great-circle to Kaaba).
  static const kaabaLat = 21.422487, kaabaLng = 39.826206;
  static double qibla(double lat, double lng) {
    final dl = _d2r(kaabaLng - lng);
    final p1 = _d2r(lat), p2 = _d2r(kaabaLat);
    final y = math.sin(dl);
    final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
    return _fix(_r2d(math.atan2(y, x)), 360);
  }

  /// Distance to Kaaba in km (haversine).
  static double distanceToKaaba(double lat, double lng) {
    const r = 6371.0;
    final dLat = _d2r(kaabaLat - lat), dLng = _d2r(kaabaLng - lng);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_d2r(lat)) * math.cos(_d2r(kaabaLat)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }
}
