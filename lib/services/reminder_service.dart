import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/settings.dart';
import 'data_repo.dart';
import 'notification_service.dart';
import 'prayer_service.dart';

/// Periodic salawat / dhikr reminders. All texts come from the verified Hisn al-Muslim dataset
/// (assets/adhkar/adhkar.json); nothing is generated.
class ReminderConfig {
  final bool enabled;
  final int interval; // minutes
  final String kind; // salawat | dhikr | both
  final String sound; // reminder sound id or 'none'
  final int fromHour, toHour; // active window (wall clock of the selected city)
  const ReminderConfig({this.enabled = false, this.interval = 60, this.kind = 'both', this.sound = 'mishari', this.fromHour = 8, this.toHour = 22});

  ReminderConfig copyWith({bool? enabled, int? interval, String? kind, String? sound, int? fromHour, int? toHour}) => ReminderConfig(
      enabled: enabled ?? this.enabled, interval: interval ?? this.interval, kind: kind ?? this.kind,
      sound: sound ?? this.sound, fromHour: fromHour ?? this.fromHour, toHour: toHour ?? this.toHour);

  Map<String, dynamic> toJson() => {'e': enabled, 'i': interval, 'k': kind, 's': sound, 'f': fromHour, 't': toHour};
  factory ReminderConfig.fromJson(Map<String, dynamic> j) => ReminderConfig(
      enabled: j['e'] ?? false, interval: j['i'] ?? 60, kind: j['k'] ?? 'both', sound: j['s'] ?? 'mishari',
      fromHour: j['f'] ?? 8, toHour: j['t'] ?? 22);
}

/// Zikr ids in the dataset.
const salawatIds = ['23-1', '23-2'];
const dhikrIds = ['27-18', '27-21', '131-6', '131-12', '27-10'];

class ReminderNotifier extends Notifier<ReminderConfig> {
  @override
  ReminderConfig build() {
    final raw = prefsInstance.getString('reminders');
    if (raw != null) {
      try {
        return ReminderConfig.fromJson(jsonDecode(raw));
      } catch (_) {}
    }
    return const ReminderConfig();
  }

  Future<void> update(ReminderConfig Function(ReminderConfig) f) async {
    state = f(state);
    await prefsInstance.setString('reminders', jsonEncode(state.toJson()));
    await ReminderService.schedule(ref.read(settingsProvider), state);
  }
}

final reminderProvider = NotifierProvider<ReminderNotifier, ReminderConfig>(ReminderNotifier.new);

class ReminderService {
  static const baseId = 70000;
  static const maxItems = 120;

  static Future<List<Zikr>> pool(String kind) async {
    final d = await loadAdhkar();
    final all = {for (final c in d.chapters) for (final i in c.items) i.id: i};
    final ids = kind == 'salawat' ? salawatIds : kind == 'dhikr' ? dhikrIds : [...salawatIds, ...dhikrIds];
    return [for (final id in ids) if (all[id] != null) all[id]!];
  }

  /// (title, body) for the k-th reminder.
  static Future<(String, String)> textFor(AppSettings s, ReminderConfig c, int k) async {
    final p = await pool(c.kind);
    if (p.isEmpty) return ('صدقة', 'اذكر الله');
    // alternate salawat and dhikr when kind == both
    Zikr z;
    if (c.kind == 'both') {
      final sal = p.where((e) => salawatIds.contains(e.id)).toList();
      final dh = p.where((e) => dhikrIds.contains(e.id)).toList();
      z = k.isEven ? dh[(k ~/ 2) % dh.length] : sal[(k ~/ 2) % sal.length];
    } else {
      z = p[k % p.length];
    }
    final isSalawat = salawatIds.contains(z.id);
    final title = L2(s).t(isSalawat ? 'صلِّ على النبي ﷺ' : 'اذكر الله', isSalawat ? 'Send salawat on the Prophet ﷺ' : 'Remember Allah');
    return (title, z.text);
  }

  static Future<void> schedule(AppSettings s, ReminderConfig c) async {
    // cancel our old range
    for (var i = 0; i < maxItems; i++) {
      await NotificationService.cancelId(baseId + i);
    }
    if (!c.enabled) return;
    final exact = await NotificationService.canExact();
    final now = DateTime.now().toUtc();
    final off = PrayerService.nowOffset(s, now);
    var n = 0, k = 0;
    // walk forward minute-aligned slots from the next whole interval
    var t = DateTime.utc(now.year, now.month, now.day, now.hour, now.minute).add(const Duration(minutes: 1));
    final end = now.add(const Duration(days: 4));
    while (t.isBefore(end) && n < maxItems) {
      final wall = t.add(Duration(minutes: (off * 60).round()));
      final minuteOfDay = wall.hour * 60 + wall.minute;
      final startM = c.fromHour * 60, endM = c.toHour * 60;
      final inWindow = c.fromHour <= c.toHour ? (minuteOfDay >= startM && minuteOfDay <= endM) : (minuteOfDay >= startM || minuteOfDay <= endM);
      if (inWindow && (minuteOfDay - startM + 1440) % c.interval == 0) {
        final (title, body) = await textFor(s, c, k++);
        await NotificationService.scheduleReminder(baseId + n, t, title, body, c.sound, exact);
        n++;
      }
      t = t.add(const Duration(minutes: 1));
    }
  }
}

class L2 {
  final AppSettings s;
  L2(this.s);
  String t(String ar, String en) => s.lang == 'ar' || s.lang == 'ur' ? ar : en;
}
