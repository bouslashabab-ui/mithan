import 'package:hijri/hijri_calendar.dart';

const hijriMonthsAr = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
];
const hijriMonthsEn = [
  'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula', 'Jumada al-Akhirah',
  'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhul Qa'dah", 'Dhul Hijjah'
];
const weekdaysAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const weekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const gregMonthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const gregMonthsEn = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'
];

class HDate {
  final int year, month, day;
  const HDate(this.year, this.month, this.day);
}

/// Hijri (Umm al-Qura table) date for a Gregorian civil date, with a user offset in days.
/// The result is a *calculated* date, not a confirmed local moon sighting.
HDate toHijri(DateTime civil, {int offset = 0}) {
  final d = DateTime(civil.year, civil.month, civil.day).add(Duration(days: offset));
  final h = HijriCalendar.fromDate(d);
  return HDate(h.hYear, h.hMonth, h.hDay);
}

DateTime fromHijri(int y, int m, int d, {int offset = 0}) {
  final g = HijriCalendar().hijriToGregorian(y, m, d);
  return DateTime(g.year, g.month, g.day).subtract(Duration(days: offset));
}

int hijriMonthLength(int y, int m) => HijriCalendar().getDaysInMonth(y, m);

class Occasion {
  final int month, day;
  final String ar, en;
  final String kind; // 'eid' | 'holy' | 'fast' | 'event'
  const Occasion(this.month, this.day, this.ar, this.en, this.kind);
}

const occasions = [
  Occasion(1, 1, 'رأس السنة الهجرية', 'Islamic New Year', 'event'),
  Occasion(1, 9, 'تاسوعاء (صيام مستحب)', "Tasu'a (recommended fast)", 'fast'),
  Occasion(1, 10, 'يوم عاشوراء', 'Day of Ashura', 'fast'),
  Occasion(3, 12, 'المولد النبوي الشريف', 'Mawlid al-Nabi', 'event'),
  Occasion(7, 27, 'ليلة الإسراء والمعراج (27 رجب)', "Isra' and Mi'raj", 'event'),
  Occasion(8, 15, 'ليلة النصف من شعبان', "Mid-Sha'ban night", 'event'),
  Occasion(9, 1, 'أول رمضان', 'First of Ramadan', 'holy'),
  Occasion(9, 21, 'العشر الأواخر (بداية)', 'Last ten nights begin', 'holy'),
  Occasion(9, 27, 'ليلة القدر (يُرجى 27)', 'Laylat al-Qadr (likely 27th)', 'holy'),
  Occasion(10, 1, 'عيد الفطر المبارك', 'Eid al-Fitr', 'eid'),
  Occasion(12, 1, 'بداية العشر من ذي الحجة', 'First 10 days of Dhul Hijjah', 'holy'),
  Occasion(12, 8, 'يوم التروية', 'Day of Tarwiyah', 'event'),
  Occasion(12, 9, 'يوم عرفة', 'Day of Arafah', 'fast'),
  Occasion(12, 10, 'عيد الأضحى المبارك', 'Eid al-Adha', 'eid'),
  Occasion(12, 11, 'أيام التشريق', 'Days of Tashreeq', 'event'),
];

Occasion? occasionOn(int m, int d) {
  for (final o in occasions) {
    if (o.month == m && o.day == d) return o;
  }
  return null;
}

/// Is this civil date a recommended fasting day other than occasions: Mon/Thu, White days (13-15)?
String? fastingHint(DateTime civil, HDate h) {
  if (h.month == 9) return 'ramadan';
  if (h.month == 10 && h.day == 1) return null; // Eid, fasting forbidden
  if (h.month == 12 && h.day >= 10 && h.day <= 13) return null;
  if (h.day >= 13 && h.day <= 15) return 'white';
  if (civil.weekday == DateTime.monday || civil.weekday == DateTime.thursday) return 'monthu';
  return null;
}

class UpcomingOccasion {
  final Occasion o;
  final DateTime date;
  final int days;
  UpcomingOccasion(this.o, this.date, this.days);
}

/// Next occurrences of key occasions after [from].
List<UpcomingOccasion> upcomingOccasions(DateTime from, {int offset = 0, int limit = 6}) {
  final start = DateTime(from.year, from.month, from.day);
  final out = <UpcomingOccasion>[];
  final h0 = toHijri(start, offset: offset);
  for (var y = h0.year; y <= h0.year + 1; y++) {
    for (final o in occasions) {
      final dt = fromHijri(y, o.month, o.day, offset: offset);
      final diff = dt.difference(start).inDays;
      if (diff >= 0) out.add(UpcomingOccasion(o, dt, diff));
    }
  }
  out.sort((a, b) => a.days.compareTo(b.days));
  return out.take(limit).toList();
}
