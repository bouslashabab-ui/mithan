import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/db.dart';
import '../services/data_repo.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import '../widgets/common.dart';

class SelfCheckScreen extends ConsumerStatefulWidget {
  const SelfCheckScreen({super.key});
  @override
  ConsumerState<SelfCheckScreen> createState() => _SelfCheckScreenState();
}

class _SelfCheckScreenState extends ConsumerState<SelfCheckScreen> {
  final List<(String, bool, String)> rows = [];
  bool busy = false;

  Future<void> _run() async {
    setState(() { busy = true; rows.clear(); });
    final s = ref.read(settingsProvider);
    final l = context.l;
    Future<void> add(String name, Future<(bool, String)> Function() f) async {
      try {
        final r = await f();
        rows.add((name, r.$1, r.$2));
      } catch (e) {
        rows.add((name, false, '$e'));
      }
      if (mounted) setState(() {});
    }
    await add(l.s('إذن الإشعارات', 'Notification permission'), () async {
      final ok = await NotificationService.notificationsAllowed();
      return (ok, ok ? 'OK' : l.s('غير مفعّل. فعّله من الإعدادات', 'Not enabled'));
    });
    await add(l.s('المنبّهات الدقيقة', 'Exact alarms'), () async {
      final ok = await NotificationService.canExact();
      return (ok, ok ? 'OK' : l.s('غير مسموح. قد يتأخر الأذان دقائق', 'Not allowed. Adhan may be late'));
    });
    await add(l.s('الأذان المجدول', 'Scheduled alerts'), () async {
      final p = await NotificationService.pending();
      return (p.isNotEmpty || !s.notifEnabled, '${p.length} ${l.s('تنبيه مجدول', 'scheduled')}');
    });
    await add(l.s('قاعدة البيانات', 'Database'), () async {
      await DB.setKv('selfcheck', '1');
      final v = await DB.getKv('selfcheck');
      return (v == '1', v == '1' ? 'OK' : 'fail');
    });
    await add(l.s('نص القرآن', 'Quran data'), () async {
      final d = await QuranRepo.surah(114);
      final f = await QuranRepo.surah(2);
      return (d.ayahs.length == 6 && f.ayahs.length == 286, '114 surahs, 6236 ayahs');
    });
    await add(l.s('الأذكار', 'Adhkar data'), () async {
      final d = await loadAdhkar();
      return (d.chapters.isNotEmpty, '${d.chapters.length} ${l.s('باب', 'chapters')}');
    });
    await add(l.s('خدمة الموقع', 'Location service'), () async {
      final on = await Geolocator.isLocationServiceEnabled();
      return (on, on ? 'OK' : l.s('مغلقة (يمكنك اختيار مدينة يدوياً)', 'Off (manual city works)'));
    });
    await add(l.s('حساس البوصلة', 'Compass sensor'), () async {
      final e = await FlutterCompass.events?.first.timeout(const Duration(seconds: 3));
      return (e?.heading != null, e?.heading != null ? 'OK' : l.s('غير متوفر', 'Not available'));
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('فحص التطبيق', 'Self-check'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        FilledButton.icon(onPressed: busy ? null : _run, icon: const Icon(Icons.fact_check), label: Text(l.s('شغّل الفحص', 'Run check'))),
        const SizedBox(height: 12),
        for (final r in rows)
          ListTile(leading: Icon(r.$2 ? Icons.check_circle : Icons.error, color: r.$2 ? t.success : t.warning), title: Text(r.$1), subtitle: Text(r.$3)),
        SectionTitle(l.s('اختبارات', 'Tests')),
        MCard(child: Column(children: [
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.notifications_active), title: Text(l.s('أرسل تنبيه تجريبي', 'Send test alert')), onTap: () async {
            await NotificationService.requestPermission();
            await NotificationService.preview(s, s.notif[0]);
          }),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.widgets), title: Text(l.s('تحديث الودجت', 'Refresh home-screen widget')), subtitle: Text(l.s('أضف ودجت "مِئذان" من شاشة الهاتف الرئيسية (ضغطة مطولة > الودجت)', 'Add the MITHAN widget from your home screen (long-press > Widgets)'), style: const TextStyle(fontSize: 11)), onTap: () async {
            await WidgetService.update(s);
            if (context.mounted) toast(context, l.s('تم', 'Done'));
          }),
        ])),
      ]),
    );
  }
}
