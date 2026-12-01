import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../widgets/common.dart';
import 'calendar_screen.dart';
import 'qibla_screen.dart';
import 'reminders_screen.dart';
import 'ramadan_screen.dart';
import 'selfcheck_screen.dart';
import 'settings_screen.dart';
import 'tasbih_screen.dart';
import 'tracker_screen.dart';
import 'prayer_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final t = mt(context);
    final items = <(IconData, String, Widget)>[
      (Icons.explore, l.s('اتجاه القبلة', 'Qibla'), const QiblaScreen()),
      (Icons.fingerprint, l.s('المسبحة', 'Tasbih'), const TasbihScreen()),
      (Icons.bar_chart, l.s('متابعة الصلاة', 'Prayer tracker'), const TrackerScreen()),
      (Icons.calendar_month, l.s('التقويم الهجري', 'Hijri calendar'), const CalendarScreen()),
      (Icons.nights_stay, l.s('وضع رمضان', 'Ramadan'), const RamadanScreen()),
      (Icons.notifications_active, l.s('تذكير الصلاة على النبي والذكر', 'Salawat & dhikr reminders'), const RemindersScreen()),
      (Icons.library_music, l.s('مكتبة الأذان', 'Adhan library'), const AdhanLibraryScreen()),
      (Icons.fact_check, l.s('فحص التطبيق والودجت', 'Self-check & widget'), const SelfCheckScreen()),
      (Icons.settings, l.s('الإعدادات', 'Settings'), const SettingsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.s('المزيد', 'More'))),
      body: GridView.count(
        crossAxisCount: 2, padding: const EdgeInsets.all(16), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3,
        children: [
          for (final i in items)
            MCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => i.$3)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(i.$1, color: t.gold, size: 34),
                const SizedBox(height: 8),
                Text(i.$2, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      ),
    );
  }
}
