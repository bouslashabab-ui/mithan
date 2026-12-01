import 'package:flutter/widgets.dart';

/// Lightweight localization system.
/// Every UI string is written as `L.s('عربي', 'English')`. Arabic and English are built in.
/// Additional languages are overlays keyed by the English string (see [_overlays]);
/// anything not translated falls back to English. Adding a language = adding one map.
class L {
  final String lang; // 'ar' | 'en' | 'fr' | 'tr' | 'ur' | 'id'
  const L(this.lang);

  static const supported = <String, String>{
    'ar': 'العربية',
    'en': 'English',
    'fr': 'Français',
    'tr': 'Türkçe',
    'ur': 'اردو',
    'id': 'Bahasa Indonesia',
  };
  static bool isRtlLang(String l) => l == 'ar' || l == 'ur';

  bool get rtl => isRtlLang(lang);
  bool get ar => lang == 'ar';

  String s(String arabic, String english) {
    if (lang == 'ar') return arabic;
    if (lang == 'en') return english;
    return _overlays[lang]?[english] ?? (lang == 'ur' ? arabic : english);
  }

  static const Map<String, Map<String, String>> _overlays = {
    'fr': {
      'Home': 'Accueil', 'Quran': 'Coran', 'Adhkar': 'Invocations', 'Qibla': 'Qibla', 'More': 'Plus',
      'Fajr': 'Fajr', 'Sunrise': 'Lever du soleil', 'Dhuhr': 'Dhuhr', 'Asr': 'Asr', 'Maghrib': 'Maghrib', 'Isha': 'Isha',
      'Settings': 'Paramètres', 'Language': 'Langue', 'Next prayer': 'Prochaine prière', 'Search': 'Rechercher',
      'Save': 'Enregistrer', 'Cancel': 'Annuler', 'Reset': 'Réinitialiser', 'Tasbih': 'Tasbih',
      'Prayer tracker': 'Suivi des prières', 'Hijri calendar': 'Calendrier hégirien', 'Ramadan': 'Ramadan',
      'Today': 'Aujourd\'hui', 'Theme': 'Thème', 'Location': 'Lieu', 'Privacy': 'Confidentialité', 'About': 'À propos',
    },
    'tr': {
      'Home': 'Ana sayfa', 'Quran': 'Kur\'an', 'Adhkar': 'Zikirler', 'Qibla': 'Kıble', 'More': 'Daha fazla',
      'Fajr': 'İmsak', 'Sunrise': 'Güneş', 'Dhuhr': 'Öğle', 'Asr': 'İkindi', 'Maghrib': 'Akşam', 'Isha': 'Yatsı',
      'Settings': 'Ayarlar', 'Language': 'Dil', 'Next prayer': 'Sonraki namaz', 'Search': 'Ara',
      'Save': 'Kaydet', 'Cancel': 'İptal', 'Reset': 'Sıfırla', 'Tasbih': 'Tesbih',
      'Prayer tracker': 'Namaz takibi', 'Hijri calendar': 'Hicri takvim', 'Ramadan': 'Ramazan',
      'Today': 'Bugün', 'Theme': 'Tema', 'Location': 'Konum', 'Privacy': 'Gizlilik', 'About': 'Hakkında',
    },
    'id': {
      'Home': 'Beranda', 'Quran': 'Al-Qur\'an', 'Adhkar': 'Dzikir', 'Qibla': 'Kiblat', 'More': 'Lainnya',
      'Fajr': 'Subuh', 'Sunrise': 'Terbit', 'Dhuhr': 'Zuhur', 'Asr': 'Asar', 'Maghrib': 'Magrib', 'Isha': 'Isya',
      'Settings': 'Pengaturan', 'Language': 'Bahasa', 'Next prayer': 'Salat berikutnya', 'Search': 'Cari',
      'Save': 'Simpan', 'Cancel': 'Batal', 'Reset': 'Atur ulang', 'Tasbih': 'Tasbih',
      'Prayer tracker': 'Pelacak salat', 'Hijri calendar': 'Kalender Hijriah', 'Ramadan': 'Ramadan',
      'Today': 'Hari ini', 'Theme': 'Tema', 'Location': 'Lokasi', 'Privacy': 'Privasi', 'About': 'Tentang',
    },
    'ur': {
      'Home': 'ہوم', 'Quran': 'قرآن', 'Adhkar': 'اذکار', 'Qibla': 'قبلہ', 'More': 'مزید',
      'Fajr': 'فجر', 'Sunrise': 'طلوع آفتاب', 'Dhuhr': 'ظہر', 'Asr': 'عصر', 'Maghrib': 'مغرب', 'Isha': 'عشاء',
      'Settings': 'ترتیبات', 'Language': 'زبان', 'Next prayer': 'اگلی نماز', 'Search': 'تلاش',
      'Save': 'محفوظ کریں', 'Cancel': 'منسوخ', 'Reset': 'ری سیٹ', 'Tasbih': 'تسبیح',
      'Prayer tracker': 'نماز ٹریکر', 'Hijri calendar': 'ہجری کیلنڈر', 'Ramadan': 'رمضان',
      'Today': 'آج', 'Theme': 'تھیم', 'Location': 'مقام', 'Privacy': 'رازداری', 'About': 'ایپ کے بارے میں',
    },
  };

  static L of(BuildContext c) => _LScope.of(c);
}

class LScope extends InheritedWidget {
  final L l;
  const LScope({super.key, required this.l, required super.child});
  @override
  bool updateShouldNotify(LScope o) => o.l.lang != l.lang;
}

class _LScope {
  static L of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<LScope>()?.l ?? const L('ar');
}

extension LX on BuildContext {
  L get l => L.of(this);
}
