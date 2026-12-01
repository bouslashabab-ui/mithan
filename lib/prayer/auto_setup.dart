import 'dart:math' as math;
import '../data/cities.dart';

/// Result of the offline, rule-based setup for a place. No network, no API key, no AI model:
/// it is a published rule table (country -> calculation authority), the same defaults
/// most prayer-time apps use.
class AutoSetup {
  final String method;
  final bool hanafi;
  final int highLat; // index of HighLat
  final String country; // ISO code used
  final String placeAr, placeEn;
  final bool approx; // nearest known city is far away: the country is a guess
  final String reasonAr, reasonEn;
  const AutoSetup(this.method, this.hanafi, this.highLat, this.country, this.placeAr, this.placeEn, this.approx, this.reasonAr, this.reasonEn);
}

class _Rule {
  final String method;
  final bool hanafi;
  final String ar, en;
  const _Rule(this.method, this.ar, this.en, {this.hanafi = false});
}

const Map<String, _Rule> _rules = {
  'EG': _Rule('egypt', 'مصر: الهيئة المصرية العامة للمساحة', 'Egypt: Egyptian General Authority of Survey'),
  'SD': _Rule('egypt', 'السودان: الهيئة المصرية (المعتاد)', 'Sudan: Egyptian authority (common)'),
  'LY': _Rule('egypt', 'ليبيا: الهيئة المصرية (المعتاد)', 'Libya: Egyptian authority (common)'),
  'SA': _Rule('makkah', 'السعودية: أم القرى', 'Saudi Arabia: Umm Al-Qura'),
  'YE': _Rule('makkah', 'اليمن: أم القرى (المعتاد)', 'Yemen: Umm Al-Qura (common)'),
  'AE': _Rule('uae', 'الإمارات: الهيئة العامة للشؤون الإسلامية', 'UAE: general authority'),
  'KW': _Rule('kuwait', 'الكويت: وزارة الأوقاف', 'Kuwait: Ministry of Awqaf'),
  'QA': _Rule('qatar', 'قطر: وزارة الأوقاف', 'Qatar: Ministry of Awqaf'),
  'BH': _Rule('gulf', 'البحرين: منطقة الخليج', 'Bahrain: Gulf region'),
  'OM': _Rule('gulf', 'عُمان: منطقة الخليج', 'Oman: Gulf region'),
  'TR': _Rule('turkey', 'تركيا: رئاسة الشؤون الدينية (ديانت)', 'Turkey: Diyanet'),
  'IR': _Rule('tehran', 'إيران: معهد الجيوفيزياء بطهران', 'Iran: Tehran Geophysics Institute'),
  'PK': _Rule('karachi', 'باكستان: جامعة كراتشي، والعصر حنفي', 'Pakistan: Karachi, Hanafi Asr', hanafi: true),
  'IN': _Rule('karachi', 'الهند: جامعة كراتشي، والعصر حنفي', 'India: Karachi, Hanafi Asr', hanafi: true),
  'BD': _Rule('karachi', 'بنغلاديش: جامعة كراتشي، والعصر حنفي', 'Bangladesh: Karachi, Hanafi Asr', hanafi: true),
  'SG': _Rule('singapore', 'سنغافورة', 'Singapore'),
  'MY': _Rule('singapore', 'ماليزيا: قريبة من طريقة سنغافورة', 'Malaysia: close to the Singapore method'),
  'ID': _Rule('singapore', 'إندونيسيا: قريبة من طريقة سنغافورة', 'Indonesia: close to the Singapore method'),
  'US': _Rule('isna', 'أمريكا الشمالية: ISNA', 'North America: ISNA'),
  'CA': _Rule('isna', 'أمريكا الشمالية: ISNA', 'North America: ISNA'),
};

const _fallback = _Rule('mwl', 'رابطة العالم الإسلامي (الافتراضي لباقي الدول)', 'Muslim World League (default for other countries)');

double _km(double la1, double lo1, double la2, double lo2) {
  const r = 6371.0, p = math.pi / 180;
  final a = 0.5 - math.cos((la2 - la1) * p) / 2 + math.cos(la1 * p) * math.cos(la2 * p) * (1 - math.cos((lo2 - lo1) * p)) / 2;
  return 2 * r * math.asin(math.sqrt(a));
}

City nearestCity(double lat, double lng) {
  City best = cities.first;
  var bd = double.infinity;
  for (final c in cities) {
    final d = _km(lat, lng, c.lat, c.lng);
    if (d < bd) { bd = d; best = c; }
  }
  return best;
}

double distanceToNearestKm(double lat, double lng) {
  final c = nearestCity(lat, lng);
  return _km(lat, lng, c.lat, c.lng);
}

/// [cityId]: a chosen city from the list (exact country), or 'gps' (country taken from the nearest listed city).
AutoSetup autoSetupFor(String cityId, double lat, double lng) {
  City c;
  var approx = false;
  final listed = cities.where((x) => x.id == cityId);
  if (listed.isNotEmpty) {
    c = listed.first;
  } else {
    c = nearestCity(lat, lng);
    approx = _km(lat, lng, c.lat, c.lng) > 500;
  }
  final rule = _rules[c.country] ?? _fallback;
  final high = lat.abs() > 48; // beyond this the night can be too short for the Fajr/Isha angles
  final hl = high ? 3 : 1; // angle based : middle of the night
  final ar = StringBuffer('${rule.ar}.');
  final en = StringBuffer('${rule.en}.');
  if (high) {
    ar.write(' الموقع شمال خط عرض 48 فيُستخدم حساب الخطوط العليا بالزاوية.');
    en.write(' Latitude is beyond 48 degrees, so the angle-based high-latitude rule is used.');
  }
  if (approx) {
    ar.write(' (أقرب مدينة في القائمة بعيدة، فالدولة تقديرية، راجعها.)');
    en.write(' (The nearest listed city is far, so the country is a guess. Please check.)');
  }
  return AutoSetup(rule.method, rule.hanafi, hl, c.country, c.ar, c.en, approx, ar.toString(), en.toString());
}
