import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../prayer/prayer_engine.dart';

class PrayerNotif {
  final bool adhan; // play adhan at prayer time
  final String sound; // adhan sound id
  final int before; // minutes before (0 = off)
  final String mode; // 'adhan' | 'tone' | 'vibrate' | 'silent'
  final int remind; // reminder to pray N min after adhan (0 = off)
  final int iqama; // iqama alert N min after adhan (0 = off)
  const PrayerNotif({this.adhan = true, this.sound = 'alafasy', this.before = 10, this.mode = 'adhan', this.remind = 0, this.iqama = 5});
  PrayerNotif copyWith({bool? adhan, String? sound, int? before, String? mode, int? remind, int? iqama}) => PrayerNotif(
      adhan: adhan ?? this.adhan, sound: sound ?? this.sound, before: before ?? this.before,
      mode: mode ?? this.mode, remind: remind ?? this.remind, iqama: iqama ?? this.iqama);
  Map<String, dynamic> toJson() => {'a': adhan, 's': sound, 'b': before, 'm': mode, 'r': remind, 'q': iqama};
  factory PrayerNotif.fromJson(Map<String, dynamic> j) => PrayerNotif(
      adhan: j['a'] ?? true, sound: j['s'] ?? 'alafasy', before: j.containsKey('q') ? (j['b'] ?? 10) : ((j['b'] ?? 0) == 0 ? 10 : j['b']), // saved before iqama existed: apply the new 10 min default once
      mode: j['m'] ?? 'adhan', remind: j['r'] ?? 0, iqama: j['q'] ?? 5);
}

class AppSettings {
  final String lang, theme; // theme: royal|midnight|light|emerald
  final String themeMode; // dark|light|auto (auto = follow system, picks light/midnight)
  final String cityId; // from city db, or 'gps'
  final String cityName;
  final double lat, lng;
  final String tzName; // IANA or '' = device
  final String method;
  final bool hanafi;
  final int highLat; // HighLat index
  final List<int> offsets; // 6
  final int hijriOffset;
  final bool notifEnabled;
  final List<PrayerNotif> notif; // fajr, dhuhr, asr, maghrib, isha
  final double volume;
  final bool haptics, tasbihSound, trackerEnabled, persistent, keepAwake;
  final double quranFont;
  final String quranFontFamily; // AmiriQuran | Amiri | Cairo
  final bool quranNight;
  final String reciter;
  final double playSpeed;
  final bool sfxEnabled;
  final bool showTranslation, showTafsir;
  final String adhkarLangTranslit;
  final bool autoSetup; // method / Asr / high-latitude chosen by place (rule table)
  final bool autoDone; // first-run suggestion already shown
  final bool dua; // post-adhan du'a (separate from the adhan and the iqama)

  const AppSettings({
    this.lang = 'ar', this.theme = 'royal', this.themeMode = 'dark',
    this.cityId = 'cairo', this.cityName = 'القاهرة', this.lat = 30.0444, this.lng = 31.2357,
    this.tzName = 'Africa/Cairo', this.method = 'egypt', this.hanafi = false, this.highLat = 1,
    this.offsets = const [0, 0, 0, 0, 0, 0], this.hijriOffset = 0,
    this.notifEnabled = true,
    this.notif = const [PrayerNotif(), PrayerNotif(), PrayerNotif(), PrayerNotif(), PrayerNotif()],
    this.volume = 1.0, this.haptics = true, this.tasbihSound = false, this.trackerEnabled = true,
    this.sfxEnabled = true,
    this.persistent = false, this.keepAwake = false,
    this.quranFont = 28, this.quranFontFamily = 'AmiriQuran', this.quranNight = false,
    this.reciter = 'ar.alafasy', this.playSpeed = 1.0,
    this.showTranslation = false, this.showTafsir = false, this.adhkarLangTranslit = '', this.dua = true, this.autoSetup = true, this.autoDone = false,
  });

  PrayerSettings get prayerSettings => PrayerSettings(
      method: method, hanafi: hanafi, highLat: HighLat.values[highLat], offsets: offsets);

  AppSettings copyWith({
    String? lang, String? theme, String? themeMode, String? cityId, String? cityName, double? lat, double? lng,
    String? tzName, String? method, bool? hanafi, int? highLat, List<int>? offsets, int? hijriOffset,
    bool? notifEnabled, List<PrayerNotif>? notif, double? volume, bool? haptics, bool? tasbihSound,
    bool? trackerEnabled, bool? persistent, bool? keepAwake, bool? sfxEnabled, double? quranFont, String? quranFontFamily,
    bool? quranNight, String? reciter, double? playSpeed, bool? showTranslation, bool? showTafsir, bool? dua, bool? autoSetup, bool? autoDone,
  }) =>
      AppSettings(
        lang: lang ?? this.lang, theme: theme ?? this.theme, themeMode: themeMode ?? this.themeMode,
        cityId: cityId ?? this.cityId, cityName: cityName ?? this.cityName, lat: lat ?? this.lat, lng: lng ?? this.lng,
        tzName: tzName ?? this.tzName, method: method ?? this.method, hanafi: hanafi ?? this.hanafi,
        highLat: highLat ?? this.highLat, offsets: offsets ?? this.offsets, hijriOffset: hijriOffset ?? this.hijriOffset,
        notifEnabled: notifEnabled ?? this.notifEnabled, notif: notif ?? this.notif, volume: volume ?? this.volume,
        haptics: haptics ?? this.haptics, tasbihSound: tasbihSound ?? this.tasbihSound,
        trackerEnabled: trackerEnabled ?? this.trackerEnabled, persistent: persistent ?? this.persistent,
        sfxEnabled: sfxEnabled ?? this.sfxEnabled,
        keepAwake: keepAwake ?? this.keepAwake, quranFont: quranFont ?? this.quranFont,
        quranFontFamily: quranFontFamily ?? this.quranFontFamily, quranNight: quranNight ?? this.quranNight,
        reciter: reciter ?? this.reciter, playSpeed: playSpeed ?? this.playSpeed,
        showTranslation: showTranslation ?? this.showTranslation, showTafsir: showTafsir ?? this.showTafsir, dua: dua ?? this.dua, autoSetup: autoSetup ?? this.autoSetup, autoDone: autoDone ?? this.autoDone,
      );

  Map<String, dynamic> toJson() => {
        'lang': lang, 'theme': theme, 'themeMode': themeMode, 'cityId': cityId, 'cityName': cityName,
        'lat': lat, 'lng': lng, 'tz': tzName, 'method': method, 'hanafi': hanafi, 'highLat': highLat,
        'offsets': offsets, 'hijriOffset': hijriOffset, 'notifEnabled': notifEnabled,
        'notif': notif.map((e) => e.toJson()).toList(), 'volume': volume, 'haptics': haptics,
        'tasbihSound': tasbihSound, 'tracker': trackerEnabled, 'sfx': sfxEnabled, 'persistent': persistent, 'keepAwake': keepAwake,
        'qFont': quranFont, 'qFamily': quranFontFamily, 'qNight': quranNight, 'reciter': reciter,
        'speed': playSpeed, 'qTr': showTranslation, 'qTf': showTafsir, 'dua': dua, 'autoSetup': autoSetup, 'autoDone': autoDone,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    final n = (j['notif'] as List?)?.map((e) => PrayerNotif.fromJson(Map<String, dynamic>.from(e))).toList();
    return AppSettings(
      lang: j['lang'] ?? d.lang, theme: j['theme'] ?? d.theme, themeMode: j['themeMode'] ?? d.themeMode,
      cityId: j['cityId'] ?? d.cityId, cityName: j['cityName'] ?? d.cityName,
      lat: (j['lat'] ?? d.lat).toDouble(), lng: (j['lng'] ?? d.lng).toDouble(), tzName: j['tz'] ?? d.tzName,
      method: j['method'] ?? d.method, hanafi: j['hanafi'] ?? d.hanafi, highLat: j['highLat'] ?? d.highLat,
      offsets: (j['offsets'] as List?)?.map((e) => (e as num).toInt()).toList() ?? d.offsets,
      hijriOffset: j['hijriOffset'] ?? 0, notifEnabled: j['notifEnabled'] ?? true,
      notif: (n != null && n.length == 5) ? n : d.notif, volume: (j['volume'] ?? 1.0).toDouble(),
      haptics: j['haptics'] ?? true, tasbihSound: j['tasbihSound'] ?? false, trackerEnabled: j['tracker'] ?? true,
      sfxEnabled: j['sfx'] ?? true,
      persistent: j['persistent'] ?? false, keepAwake: j['keepAwake'] ?? false,
      quranFont: (j['qFont'] ?? 28).toDouble(), quranFontFamily: j['qFamily'] ?? 'AmiriQuran',
      quranNight: j['qNight'] ?? false, reciter: j['reciter'] ?? 'ar.alafasy',
      playSpeed: (j['speed'] ?? 1.0).toDouble(), showTranslation: j['qTr'] ?? false, showTafsir: j['qTf'] ?? false, dua: j['dua'] ?? true, autoSetup: j['autoSetup'] ?? true, autoDone: j['autoDone'] ?? false,
    );
  }
}

late SharedPreferences prefsInstance;

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final raw = prefsInstance.getString('settings');
    if (raw != null) {
      try {
        return AppSettings.fromJson(jsonDecode(raw));
      } catch (_) {}
    }
    return const AppSettings();
  }

  Future<void> update(AppSettings Function(AppSettings s) f) async {
    state = f(state);
    await prefsInstance.setString('settings', jsonEncode(state.toJson()));
  }

  Future<void> replace(AppSettings s) => update((_) => s);
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
