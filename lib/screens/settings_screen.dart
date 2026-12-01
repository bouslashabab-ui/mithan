import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/ui_sfx.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';
import '../core/theme.dart';
import '../data/cities.dart';
import '../prayer/prayer_engine.dart';
import '../services/db.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'prayer_screen.dart';
import '../prayer/auto_setup.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _resched(WidgetRef ref) async {
    final s = ref.read(settingsProvider);
    try {
      if (s.notifEnabled) await NotificationService.reschedule(s);
      if (s.persistent) await NotificationService.showPersistent(s); else await NotificationService.hidePersistent();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final l = context.l;
    final t = mt(context);
    final names = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    return Scaffold(
      appBar: AppBar(title: Text(l.s('الإعدادات', 'Settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionTitle(l.s('الموقع', 'Location')),
        MCard(child: Column(children: [
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.location_city, color: t.gold), title: Text(s.cityName), subtitle: Text('${s.lat.toStringAsFixed(3)}, ${s.lng.toStringAsFixed(3)} · ${s.tzName.isEmpty ? l.s('الجهاز', 'device') : s.tzName}'),
              trailing: const Icon(Icons.chevron_right), onTap: () => _pickCity(context, ref)),
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.my_location, color: t.gold), title: Text(l.s('تحديد موقعي (GPS)', 'Use my GPS location')), onTap: () async {
            final r = await LocationService.detect();
            if (!context.mounted) return;
            if (r.result == GpsResult.ok) {
              await n.update((x) => x.copyWith(cityId: 'gps', cityName: l.s('موقعي الحالي', 'My location'), lat: r.lat, lng: r.lng, tzName: r.tz));
              final note = await applyAutoSetup(ref, l);
              await _resched(ref);
              if (context.mounted) toast(context, note ?? l.s('تم تحديث الموقع', 'Location updated'));
            } else {
              final msg = {
                GpsResult.serviceOff: l.s('خدمة الموقع مغلقة', 'Location service is off'),
                GpsResult.denied: l.s('تم رفض إذن الموقع. اختر مدينتك يدوياً.', 'Location permission denied. Pick your city manually.'),
                GpsResult.deniedForever: l.s('إذن الموقع مرفوض نهائياً. افتح إعدادات التطبيق.', 'Permission permanently denied. Open app settings.'),
                GpsResult.error: l.s('تعذر تحديد الموقع', 'Could not get location'),
              }[r.result]!;
              toast(context, msg);
              if (r.result == GpsResult.deniedForever) LocationService.openAppSettings();
            }
          }),
        ])),
        SectionTitle(l.s('حساب المواقيت', 'Calculation')),
        MCard(child: Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero, activeColor: t.gold,
            title: Text(l.s('الضبط التلقائي حسب موقعي', 'Auto setup by my location')),
            subtitle: Text(autoSetupFor(s.cityId, s.lat, s.lng).let((a) => l.s(a.reasonAr, a.reasonEn))),
            value: s.autoSetup,
            onChanged: (v) async {
              await n.update((x) => x.copyWith(autoSetup: v));
              if (v) await applyAutoSetup(ref, l);
              await _resched(ref);
            },
          ),
          ListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('طريقة الحساب', 'Method')), subtitle: Text(methodLabel(s.method, l)), trailing: const Icon(Icons.chevron_right), onTap: () async {
            final id = await showDialog<String>(context: context, builder: (c) => SimpleDialog(title: Text(l.s('طريقة الحساب', 'Method')), children: [
              for (final m in calcMethods) SimpleDialogOption(onPressed: () => Navigator.pop(c, m.id), child: Text(l.s(m.nameAr, m.nameEn))),
            ]));
            if (id != null) { await n.update((x) => x.copyWith(method: id, autoSetup: false)); await _resched(ref); }
          }),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('العصر بالمذهب الحنفي', 'Hanafi Asr')), value: s.hanafi, onChanged: (v) async { await n.update((x) => x.copyWith(hanafi: v, autoSetup: false)); await _resched(ref); }),
          ListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('الخطوط العليا', 'High latitudes')), subtitle: Text(l.s(['بدون', 'منتصف الليل', 'سبع الليل', 'حسب الزاوية'][s.highLat], ['None', 'Middle of the night', 'One seventh', 'Angle based'][s.highLat])), onTap: () async {
            final i = await showDialog<int>(context: context, builder: (c) => SimpleDialog(children: [for (var i = 0; i < 4; i++) SimpleDialogOption(onPressed: () => Navigator.pop(c, i), child: Text(l.s(['بدون', 'منتصف الليل', 'سبع الليل', 'حسب الزاوية'][i], ['None', 'Middle of the night', 'One seventh', 'Angle based'][i])))]));
            if (i != null) { await n.update((x) => x.copyWith(highLat: i, autoSetup: false)); await _resched(ref); }
          }),
          ExpansionTile(tilePadding: EdgeInsets.zero, title: Text(l.s('تعديل يدوي بالدقائق', 'Manual adjustment (minutes)')), children: [
            for (var i = 0; i < 6; i++) Row(children: [
              Expanded(child: Text(l.s(names[i], prayerNamesEn[i]))),
              IconButton(icon: const Icon(Icons.remove), onPressed: () async { final o = [...s.offsets]; o[i] = (o[i] - 1).clamp(-30, 30); await n.update((x) => x.copyWith(offsets: o)); await _resched(ref); }),
              SizedBox(width: 30, child: Text('${s.offsets[i]}', textAlign: TextAlign.center)),
              IconButton(icon: const Icon(Icons.add), onPressed: () async { final o = [...s.offsets]; o[i] = (o[i] + 1).clamp(-30, 30); await n.update((x) => x.copyWith(offsets: o)); await _resched(ref); }),
            ]),
          ]),
        ])),
        SectionTitle(l.s('التنبيهات', 'Notifications')),
        MCard(child: Column(children: [
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('تنبيهات الصلاة', 'Prayer alerts')), value: s.notifEnabled, onChanged: (v) async {
            if (v) {
              final ok = await NotificationService.requestPermission();
              if (!ok && context.mounted) toast(context, l.s('الإذن مرفوض. فعّل الإشعارات من إعدادات النظام.', 'Permission denied. Enable notifications in system settings.'));
              if (!await NotificationService.canExact()) await NotificationService.requestExact();
            }
            await n.update((x) => x.copyWith(notifEnabled: v));
            if (v) { await _resched(ref); } else { try { await NotificationService.reschedule(ref.read(settingsProvider)); } catch (_) {} }
          }),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.tune), title: Text(l.s('تخصيص كل صلاة (الصوت، التذكير)', 'Per-prayer sound & reminders')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerNotifScreen()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.library_music), title: Text(l.s('مكتبة الأذان', 'Adhan library')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdhanLibraryScreen()))),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('إشعار دائم بالمواقيت', 'Persistent prayer-times notification')), value: s.persistent, onChanged: (v) async { await n.update((x) => x.copyWith(persistent: v)); await _resched(ref); }),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.battery_saver), title: Text(l.s('استثناء من توفير البطارية', 'Battery optimisation settings')), subtitle: Text(l.s('مهم لنجاح الأذان في الخلفية على بعض الأجهزة', 'Important for adhan reliability on some phones'), style: const TextStyle(fontSize: 11)), onTap: NotificationService.openBatterySettings),
        ])),
        SectionTitle(l.s('المظهر واللغة', 'Appearance & language')),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, children: [for (final th in MTheme.all) ChoiceChip(label: Text(l.s(th.nameAr, th.nameEn)), selected: s.theme == th.id && s.themeMode != 'auto', onSelected: (_) => n.update((x) => x.copyWith(theme: th.id, themeMode: th.dark ? 'dark' : 'light')))]),
          const SizedBox(height: 8),
          ChoiceChip(label: Text(l.s('تلقائي (حسب النظام)', 'Auto (system)')), selected: s.themeMode == 'auto', onSelected: (_) => n.update((x) => x.copyWith(themeMode: 'auto'))),
          const Divider(),
          Wrap(spacing: 8, children: [for (final e in L.supported.entries) ChoiceChip(label: Text(e.value), selected: s.lang == e.key, onSelected: (_) async { await n.update((x) => x.copyWith(lang: e.key)); await _resched(ref); })]),
        ])),
        SectionTitle(l.s('عام', 'General')),
        MCard(child: Column(children: [
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('الاهتزاز', 'Haptics')), value: s.haptics, onChanged: (v) => n.update((x) => x.copyWith(haptics: v))),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('صوت المسبحة', 'Tasbih click sound')), value: s.tasbihSound, onChanged: (v) => n.update((x) => x.copyWith(tasbihSound: v))),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('أصوات التفاعل', 'Interaction sounds')), subtitle: Text(l.s('صوت عند الضغط والتنقل', 'Sounds on taps and navigation'), style: const TextStyle(fontSize: 11)), value: s.sfxEnabled, onChanged: (v) { UISfx.toggle(); n.update((x) => x.copyWith(sfxEnabled: v)); }),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.s('متابعة الصلاة', 'Prayer tracker')), value: s.trackerEnabled, onChanged: (v) => n.update((x) => x.copyWith(trackerEnabled: v))),
        ])),
        SectionTitle(l.s('التحديثات', 'Updates')),
        MCard(child: Column(children: [
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.system_update), title: const Text('تحقق من التحديثات'), subtitle: const Text('تثبيت النسخة الجديدة فوق القديمة مباشرة', style: TextStyle(fontSize: 11)), onTap: () async {
            if (!UpdateService.supported) { toast(context, 'التحديث متاح على أندرويد فقط'); return; }
            try {
              final info = await UpdateService.check();
              if (!context.mounted) return;
              if (info == null) { toast(context, 'أنت على آخر نسخة'); } else { await showUpdateDialog(context, info); }
            } catch (e) {
              if (context.mounted) toast(context, 'تعذر التحقق من التحديثات: $e');
            }
          }),
        ])),
        SectionTitle(l.s('النسخ الاحتياطي', 'Backup')),
        MCard(child: Column(children: [
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.upload), title: Text(l.s('تصدير بياناتي', 'Export my data')), subtitle: Text(l.s('المتابعة، العلامات، الأذكار، السبحة', 'Tracker, bookmarks, adhkar, tasbih'), style: const TextStyle(fontSize: 11)), onTap: () async {
            final j = await DB.exportAll();
            final all = '{"settings":${prefsInstance.getString('settings') ?? '{}'},"data":$j}';
            await SharePlus.instance.share(ShareParams(text: all, subject: 'MITHAN backup'));
          }),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.download), title: Text(l.s('استيراد من الحافظة', 'Import from clipboard')), subtitle: Text(l.s('انسخ نص النسخة الاحتياطية ثم اضغط هنا', 'Copy the backup text, then tap here'), style: const TextStyle(fontSize: 11)), onTap: () async {
            final c = await Clipboard.getData('text/plain');
            try {
              final m = (await _decode(c?.text ?? ''));
              await DB.importAll(m.$2);
              if (m.$1 != null) await n.replace(AppSettings.fromJson(m.$1!));
              if (context.mounted) toast(context, l.s('تمت الاستعادة', 'Restored'));
            } catch (_) {
              if (context.mounted) toast(context, l.s('النص في الحافظة ليس نسخة صحيحة', 'Clipboard does not hold a valid backup'));
            }
          }),
        ])),
        const SizedBox(height: 20),
        Center(child: Text('صدقة v1.0.1\n${l.s('بدون إعلانات · بدون حسابات · يعمل بدون إنترنت', 'No ads · No accounts · Works offline')}', textAlign: TextAlign.center, style: TextStyle(color: t.text2, fontSize: 12))),
      ]),
    );
  }

  Future<(Map<String, dynamic>?, String)> _decode(String text) async {
    final j = _json(text);
    if (j.containsKey('data')) return (Map<String, dynamic>.from(j['settings'] ?? {}), _enc(j['data']));
    return (null, text);
  }

  Map<String, dynamic> _json(String t) => (const _J()).parse(t);
  String _enc(dynamic d) => const _J().enc(d);

  void _pickCity(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final c = await showModalBottomSheet<City>(context: context, isScrollControlled: true, builder: (b) => _CityPicker(l: l));
    if (c != null) {
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(cityId: c.id, cityName: l.ar ? c.ar : c.en, lat: c.lat, lng: c.lng, tzName: c.tz));
      final note = await applyAutoSetup(ref, l);
      await _resched(ref);
      if (context.mounted && note != null) toast(context, note);
    }
  }
}

class _J {
  const _J();
  Map<String, dynamic> parse(String t) => Map<String, dynamic>.from(jsonDecode(t) as Map);
  String enc(dynamic d) => jsonEncode(d);
}

class _CityPicker extends StatefulWidget {
  final L l;
  const _CityPicker({required this.l});
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final list = cities.where((c) => q.isEmpty || c.ar.contains(q) || c.en.toLowerCase().contains(q.toLowerCase())).toList();
    return SafeArea(child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(height: MediaQuery.of(context).size.height * 0.75, child: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(autofocus: true, onChanged: (v) => setState(() => q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.s('ابحث عن مدينة', 'Search city')))),
        Expanded(child: ListView(children: [for (final c in list) ListTile(title: Text(l.ar ? c.ar : c.en), subtitle: Text('${c.en} · ${c.country}'), onTap: () => Navigator.pop(context, c))])),
      ])),
    ));
  }
}


extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

/// Applies the rule-based setup for the current place when auto setup is on.
/// Returns a short Arabic/English note describing what was chosen (null if nothing changed).
Future<String?> applyAutoSetup(WidgetRef ref, L l) async {
  final s = ref.read(settingsProvider);
  if (!s.autoSetup) return null;
  final a = autoSetupFor(s.cityId, s.lat, s.lng);
  await ref.read(settingsProvider.notifier).update((x) => x.copyWith(method: a.method, hanafi: a.hanafi, highLat: a.highLat, autoDone: true));
  return l.s('ضبطنا لك: ${a.reasonAr}', 'Set for you: ${a.reasonEn}');
}
