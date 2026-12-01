import 'dart:io' show File, Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/l10n.dart';
import '../core/settings.dart';
import 'prayer_service.dart';

class AdhanSound {
  final String id, ar, en, raw, asset, credit;
  const AdhanSound(this.id, this.ar, this.en, this.raw, this.asset, this.credit);
}

const adhanSounds = [
  AdhanSound('beautiful', 'أذان كامل - هادئ', 'Full adhan - calm', 'adhan_beautiful', 'assets/audio/adhan_beautiful.mp3',
      'Wikimedia Commons "Beautiful adhan" (CC0, Adam-synagda)'),
  AdhanSound('short', 'أذان قصير', 'Short adhan', 'adhan_short', 'assets/audio/adhan_short.mp3',
      'Wikimedia Commons "Adhan.ogg" (CC0, Aishatu98)'),
  AdhanSound('aaqib', 'أذان - عاقب عزيز', 'Adhan - Aaqib Azeez', 'adhan_aaqib', 'assets/audio/adhan_aaqib.mp3',
      'Wikimedia Commons "The Adhan - Muslim Call to Prayer - Aaqib Azeez" (CC BY-SA 4.0, Atcovi)'),
  AdhanSound('makkah_isha', 'أذان الحرم المكي - العشاء', 'Makkah Haram - Isha', 'adhan_makkah_isha', 'assets/audio/adhan_makkah_isha.mp3',
      'archive.org AlharamAlmakki_20150129_1734 (personal use)'),
  AdhanSound('madinah_surayhi', 'أذان المدينة - السريحي', 'Madinah - Sheikh Surayhi', 'adhan_madinah_surayhi', 'assets/audio/adhan_madinah_surayhi.mp3',
      'archive.org MadinahAsrAdhan2913SheikhSurayhi (personal use)'),
  AdhanSound('makkah_fajr_khoja', 'أذان مكة - الفجر - يونس خوجة', 'Makkah Fajr - Yunus Khoja', 'adhan_makkah_fajr_khoja', 'assets/audio/adhan_makkah_fajr_khoja.mp3',
      'archive.org MakkahAdhanAl-fajr5-9-13SheikhYunusKhoja (personal use)'),
  AdhanSound('makkah_esam', 'أذان مكة - عصام خان', 'Makkah - Esam Ali Khan', 'adhan_makkah_esam', 'assets/audio/adhan_makkah_esam.mp3',
      'archive.org 3913MakkahDuhurAdhanBySheikhEsamAliKhan (personal use)'),
  AdhanSound('makkah_maghrib', 'أذان مكة - المغرب - خوجة', 'Makkah Maghrib - Khoja', 'adhan_makkah_maghrib', 'assets/audio/adhan_makkah_maghrib.mp3',
      'archive.org 2913MakkahMaghribAdhanSheikhKhoja (personal use)'),
  AdhanSound('aqsa_qazzaz', 'أذان الأقصى - ناجي القزاز', 'Al-Aqsa - Naji Al-Qazzaz', 'adhan_aqsa_qazzaz', 'assets/audio/adhan_aqsa_qazzaz.mp3',
      'archive.org 28-1445-13-10-2023 (personal use)'),
  AdhanSound('serihi', 'أذان - السريحي', 'Adhan - Al Serihi', 'adhan_serihi', 'assets/audio/adhan_serihi.mp3',
      'archive.org AthanAlSerihi (personal use)'),
  AdhanSound('ali_mulla', 'أذان - علي ملا', 'Adhan - Ali Mulla', 'adhan_ali_mulla', 'assets/audio/adhan_ali_mulla.mp3',
      'archive.org athan__201409 (personal use)'),
  AdhanSound('esam_beautiful', 'أذان جميل - عصام خان', 'Beautiful - Esam Khan', 'adhan_esam_beautiful', 'assets/audio/adhan_esam_beautiful.mp3',
      'archive.org ABeautifulAzanSheikhEsamKhan (personal use)'),
  AdhanSound('khoja_jumoah', 'أذان - خوجة', 'Adhan - Khoja', 'adhan_khoja_jumoah', 'assets/audio/adhan_khoja_jumoah.mp3',
      'archive.org Peaseathan_aljumoah (personal use)'),
  AdhanSound('iran', 'أذان إيراني جميل', 'Beautiful Iranian adhan', 'adhan_iran', 'assets/audio/adhan_iran.mp3',
      'archive.org beautiful-azan-from-iran (personal use)'),
  AdhanSound('kaaba', 'أذان الكعبة', 'Kaaba adhan', 'adhan_kaaba', 'assets/audio/adhan_kaaba.mp3',
      'archive.org azan-makka-kaaba (personal use)'),
];

class ReminderSound {
  final String id, ar, en;
  const ReminderSound(this.id, this.ar, this.en);
  String get raw => 'rem_$id';
  String get asset => 'assets/audio/rem_$id.mp3';
}

const reminderSounds = [
  ReminderSound('bell', 'جرس هادئ', 'Soft bell'),
  ReminderSound('bell_low', 'جرس عميق', 'Deep bell'),
  ReminderSound('chime_up', 'رنين صاعد', 'Rising chime'),
  ReminderSound('chime_down', 'رنين هابط', 'Falling chime'),
  ReminderSound('bowl', 'وعاء الصفاء', 'Singing bowl'),
  ReminderSound('drop', 'قطرة', 'Water drop'),
  ReminderSound('harp', 'قيثارة', 'Harp'),
  ReminderSound('marimba', 'ماريمبا', 'Marimba'),
  ReminderSound('two_tone', 'نغمتان', 'Two tone'),
  ReminderSound('soft_pad', 'هدوء', 'Soft pad'),
  ReminderSound('crystal', 'كريستال', 'Crystal'),
  ReminderSound('calm', 'سكينة', 'Calm'),
];

AdhanSound adhanById(String id) => adhanSounds.firstWhere((a) => a.id == id, orElse: () => adhanSounds.first);

class ScheduleReport {
  final int scheduled;
  final int days;
  final bool exact;
  final bool permitted;
  final String? error;
  const ScheduleReport(this.scheduled, this.days, this.exact, this.permitted, {this.error});
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const int daysAhead = 14;
  static const int persistentId = 99999;
  static void Function(String? payload)? onTap;

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    if (kIsWeb) return;
    await _p.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_mithan'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
      onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
    );
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a != null) {
      for (final s in adhanSounds) {
        await a.createNotificationChannel(AndroidNotificationChannel('adhan_${s.id}', 'Adhan - ${s.en}',
            description: 'Prayer time with adhan sound', importance: Importance.max,
            sound: RawResourceAndroidNotificationSound(s.raw), audioAttributesUsage: AudioAttributesUsage.alarm));
      }
      await a.createNotificationChannel(const AndroidNotificationChannel('tone', 'Short tone',
          description: 'Prayer time with a short tone', importance: Importance.high,
          sound: RawResourceAndroidNotificationSound('chime')));
      for (final r in reminderSounds) {
        await a.createNotificationChannel(AndroidNotificationChannel('rem_${r.id}', 'Dhikr reminder - ${r.en}',
            description: 'Salawat and dhikr reminders', importance: Importance.defaultImportance,
            sound: RawResourceAndroidNotificationSound(r.raw), audioAttributesUsage: AudioAttributesUsage.notification));
      }
      await a.createNotificationChannel(const AndroidNotificationChannel('rem_silent', 'Dhikr reminder - silent',
          description: 'Salawat and dhikr reminders without sound', importance: Importance.low, playSound: false));
      await a.createNotificationChannel(const AndroidNotificationChannel('vibrate', 'Vibration only',
          description: 'Prayer time with vibration only', importance: Importance.high, playSound: false));
      await a.createNotificationChannel(const AndroidNotificationChannel('silent', 'Silent',
          description: 'Silent prayer notifications', importance: Importance.defaultImportance,
          playSound: false, enableVibration: false));
      await a.createNotificationChannel(const AndroidNotificationChannel('reminder', 'Reminders',
          description: 'Before-prayer and after-adhan reminders', importance: Importance.high,
          sound: RawResourceAndroidNotificationSound('chime')));
      await a.createNotificationChannel(const AndroidNotificationChannel('persistent', 'Persistent prayer times',
          description: 'Optional always-on notification with today\'s prayer times',
          importance: Importance.low, playSound: false, enableVibration: false));
    }
    _ready = true;
  }

  static Future<bool> notificationsAllowed() async {
    if (!_ready) return false;
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a != null) return await a.areNotificationsEnabled() ?? false;
    return true;
  }

  /// Android 13+ POST_NOTIFICATIONS / iOS permission. Called when the user turns alerts on.
  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a != null) return await a.requestNotificationsPermission() ?? false;
    final i = _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (i != null) return await i.requestPermissions(alert: true, badge: false, sound: true) ?? false;
    return true;
  }

  static Future<bool> canExact() async {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a == null) return true;
    return await a.canScheduleExactNotifications() ?? false;
  }

  static Future<void> requestExact() async {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await a?.requestExactAlarmsPermission();
  }

  static NotificationDetails _details(PrayerNotif pn, {bool reminder = false}) {
    String channel;
    String name;
    String? iosSound;
    switch (reminder ? 'reminder' : pn.mode) {
      case 'reminder':
        channel = 'reminder';
        name = 'Reminders';
        iosSound = 'chime.mp3';
        break;
      case 'tone':
        channel = 'tone';
        name = 'Short tone';
        iosSound = 'chime.mp3';
        break;
      case 'vibrate':
        channel = 'vibrate';
        name = 'Vibration only';
        break;
      case 'silent':
        channel = 'silent';
        name = 'Silent';
        break;
      default:
        final s = adhanById(pn.sound);
        channel = 'adhan_${s.id}';
        name = 'Adhan - ${s.en}';
        iosSound = '${s.raw}.mp3';
    }
    final isAdhan = channel.startsWith('adhan_');
    final sound = (channel == 'vibrate' || channel == 'silent')
        ? null
        : RawResourceAndroidNotificationSound(
            channel == 'tone' || channel == 'reminder' ? 'chime' : adhanById(pn.sound).raw);
    return NotificationDetails(
      android: AndroidNotificationDetails(channel, name,
          importance: Importance.max, priority: Priority.high, category: AndroidNotificationCategory.alarm,
          playSound: sound != null, sound: sound, enableVibration: channel != 'silent',
          audioAttributesUsage: isAdhan ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
          autoCancel: true, visibility: NotificationVisibility.public,
          styleInformation: const DefaultStyleInformation(true, true)),
      iOS: DarwinNotificationDetails(
          presentAlert: true, presentSound: iosSound != null, sound: iosSound,
          interruptionLevel: InterruptionLevel.timeSensitive),
    );
  }

  static String _name(L l, int idx) => l.s(prayerNamesAr[idx], prayerNamesEn[idx]);

  /// Cancels everything we own and schedules the next [daysAhead] days from scratch.
  /// IDs are deterministic so rescheduling can never create duplicates.
  static Future<void> Function()? afterReschedule;
  static Future<void> cancelId(int id) async {
    if (_ready) await _p.cancel(id: id);
  }


  static Future<ScheduleReport> reschedule(AppSettings s) async {
    final r = await _rescheduleCore(s);
    try {
      await afterReschedule?.call();
    } catch (_) {}
    return r;
  }

  /// Schedules one dhikr/salawat reminder (used by ReminderService).
  static Future<void> scheduleReminder(int id, DateTime at, String title, String body, String? soundId, bool exact) async {
    if (!_ready) return;
    final silent = soundId == null || soundId == 'none';
    final ch = silent ? 'rem_silent' : 'rem_$soundId';
    await _p.zonedSchedule(
        id: id, scheduledDate: _tz(at),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(ch, silent ? 'Dhikr reminder - silent' : 'Dhikr reminder - $soundId',
              importance: silent ? Importance.low : Importance.defaultImportance,
              priority: silent ? Priority.low : Priority.defaultPriority, playSound: !silent,
              sound: silent ? null : RawResourceAndroidNotificationSound('rem_$soundId'),
              styleInformation: BigTextStyleInformation(body)),
          iOS: DarwinNotificationDetails(presentAlert: true, presentSound: !silent, sound: silent ? null : 'rem_$soundId.mp3'),
        ),
        androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        title: title, body: body, payload: 'dhikr');
  }

  static Future<void> previewReminder(String title, String body, String? soundId) async {
    if (!_ready) return;
    final silent = soundId == null || soundId == 'none';
    await _p.show(
        id: 90002, title: title, body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(silent ? 'rem_silent' : 'rem_$soundId', 'Dhikr reminder',
              importance: silent ? Importance.low : Importance.defaultImportance,
              sound: silent ? null : RawResourceAndroidNotificationSound('rem_$soundId'), playSound: !silent,
              styleInformation: BigTextStyleInformation(body)),
          iOS: DarwinNotificationDetails(presentAlert: true, presentSound: !silent, sound: silent ? null : 'rem_$soundId.mp3'),
        ));
  }

  static Future<ScheduleReport> _rescheduleCore(AppSettings s) async {
    if (!_ready) return const ScheduleReport(0, 0, false, false, error: 'not-ready');
    final l = L(s.lang);
    try {
      await _p.cancelAll();
      if (s.persistent) await showPersistent(s);
      if (!s.notifEnabled) return const ScheduleReport(0, 0, true, true);
      final allowed = await notificationsAllowed();
      final exact = await canExact();
      final mode = exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
      final now = DateTime.now().toUtc();
      final today = PrayerService.todayCivil(s, now);
      var n = 0;
      for (var d = 0; d < daysAhead; d++) {
        final day = PrayerService.forDate(s, today.add(Duration(days: d)));
        for (var k = 0; k < 5; k++) {
          final pn = s.notif[k];
          final idx = fiveIdx[k];
          final at = day.times.all[idx];
          final base = (d * 5 + k) * 3;
          final name = _name(l, idx);
          final timeStr = fmt12(day.wall(at), ar: l.ar);
          if (pn.adhan && at.isAfter(now)) {
            await _p.zonedSchedule(
                id: base, scheduledDate: _tz(at), notificationDetails: _details(pn),
                androidScheduleMode: mode,
                title: l.s('حان الآن موعد أذان $name', 'It is time for $name'),
                body: '${s.cityName} - $timeStr', payload: 'prayer:$idx');
            n++;
          }
          if (pn.adhan && pn.before > 0) {
            final bt = at.subtract(Duration(minutes: pn.before));
            if (bt.isAfter(now)) {
              await _p.zonedSchedule(
                  id: base + 1, scheduledDate: _tz(bt), notificationDetails: _details(pn, reminder: true),
                  androidScheduleMode: mode,
                  title: l.s('$name بعد ${pn.before} دقيقة', '$name in ${pn.before} minutes'),
                  body: timeStr, payload: 'before:$idx');
              n++;
            }
          }
          if (pn.adhan && pn.remind > 0) {
            final rt = at.add(Duration(minutes: pn.remind));
            if (rt.isAfter(now)) {
              await _p.zonedSchedule(
                  id: base + 2, scheduledDate: _tz(rt), notificationDetails: _details(pn, reminder: true),
                  androidScheduleMode: mode,
                  title: l.s('هل صليت $name؟', 'Have you prayed $name?'),
                  body: l.s('صلاتك في وقتها، وقلبك في طمأنينة.', 'Pray on time, and let your heart be at ease.'),
                  payload: 'remind:$idx');
              n++;
            }
          }
        }
      }
      return ScheduleReport(n, daysAhead, exact, allowed);
    } catch (e) {
      return ScheduleReport(0, 0, false, false, error: e.toString());
    }
  }

  static tz.TZDateTime _tz(DateTime instant) =>
      tz.TZDateTime.fromMillisecondsSinceEpoch(tz.UTC, instant.millisecondsSinceEpoch);

  /// Lists what is actually pending in the OS scheduler (used by the self-check screen).
  static Future<List<PendingNotificationRequest>> pending() => _p.pendingNotificationRequests();

  static Future<void> preview(AppSettings s, PrayerNotif pn) async {
    if (!_ready) return;
    final l = L(s.lang);
    await _p.show(
        id: 90001, title: l.s('معاينة التنبيه', 'Notification preview'),
        body: l.s('هكذا سيظهر تنبيه الصلاة', 'This is how the prayer alert will look'),
        notificationDetails: _details(pn));
  }

  static Future<void> showPersistent(AppSettings s) async {
    if (!_ready) return;
    final l = L(s.lang);
    final now = DateTime.now().toUtc();
    final day = PrayerService.today(s, now);
    final next = computeNext(s, now);
    final lines = [
      for (final i in [0, 1, 2, 3, 4, 5])
        '${_name(l, i)}  ${fmt12(day.wall(day.times.all[i]), ar: l.ar)}'
    ].join('\n');
    final title = '${l.s('الصلاة القادمة', 'Next')}: ${_name(l, next.index)} ${fmt12(next.day.wall(next.at), ar: l.ar)}';
    StyleInformation style = BigTextStyleInformation(lines);
    try {
      final rot = (prefsInstance.getInt('mosqueRot') ?? 0) % 5 + 1;
      await prefsInstance.setInt('mosqueRot', rot);
      final bd = await rootBundle.load('assets/img/mosque_$rot.jpg');
      final f = File('${(await getTemporaryDirectory()).path}/mosque_$rot.jpg');
      await f.writeAsBytes(bd.buffer.asUint8List());
      final pic = FilePathAndroidBitmap(f.path);
      style = BigPictureStyleInformation(pic,
          largeIcon: pic, contentTitle: title, summaryText: lines, hideExpandedLargeIcon: false);
    } catch (_) {}
    await _p.show(
        id: persistentId,
        title: title,
        body: s.cityName,
        notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails('persistent', 'Persistent prayer times',
                importance: Importance.low, priority: Priority.low, ongoing: true, autoCancel: false,
                playSound: false, enableVibration: false, showWhen: false,
                styleInformation: style)));
  }

  static Future<void> hidePersistent() async {
    if (_ready) await _p.cancel(id: persistentId);
  }

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static Future<void> openBatterySettings() async {
    if (!isAndroid) return;
    try {
      await const MethodChannel('com.mithan/system').invokeMethod('batterySettings');
    } catch (_) {}
  }
}
