import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../prayer/prayer_engine.dart';
import '../services/prayer_service.dart';
import '../services/data_repo.dart';
import '../services/notification_service.dart';
import '../widgets/common.dart';

/// Iqama and the du'a after the adhan: their own settings, separate from the adhan itself.
class IqamaDuaScreen extends ConsumerWidget {
  const IqamaDuaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    Future<void> setNotif(int k, PrayerNotif Function(PrayerNotif) f) async {
      final cur = ref.read(settingsProvider);
      final n = [...cur.notif];
      n[k] = f(n[k]);
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(notif: n));
      await NotificationService.reschedule(ref.read(settingsProvider));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.s('الإقامة والدعاء بعد الأذان', 'Iqama and du\'a after adhan'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionTitle(l.s('تنبيه الإقامة (لكل صلاة)', 'Iqama alert (per prayer)')),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var k = 0; k < 5; k++) ...[
            if (k > 0) const Divider(height: 18),
            Text(l.s(prayerNamesAr[fiveIdx[k]], prayerNamesEn[fiveIdx[k]]), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final m in [0, 3, 5, 10, 15, 20])
                ChoiceChip(
                    label: Text(m == 0 ? l.s('بدون', 'Off') : l.s('بعد $m دقيقة', '$m min after')),
                    selected: s.notif[k].iqama == m,
                    onSelected: (_) => setNotif(k, (p) => p.copyWith(iqama: m))),
            ]),
          ],
        ])),
        SectionTitle(l.s('صوت الإقامة', 'Iqama voice')),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.s('الإقامة القصيرة', 'Short iqama'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(iqamaTextShort, style: TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.8, color: t.gold)),
          const SizedBox(height: 8),
          Text(
              l.s('أصوات الإقامة بأصوات المشايخ لم تُضف بعد (لا يوجد تسجيل مرخَّص). حاليًا يظهر تنبيه الإقامة نصًّا مع صوت الصلاة على النبي ﷺ.',
                  'Sheikh iqama voices are not added yet (no licensed recording). For now the iqama alert shows this text with the salawat sound.'),
              style: TextStyle(fontSize: 12, color: t.text2)),
        ])),
        SectionTitle(l.s('الدعاء بعد الأذان', 'Du\'a after the adhan')),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero, activeColor: t.gold,
            title: Text(l.s('تنبيه الدعاء بعد انتهاء الأذان', 'Du\'a alert when the adhan ends')),
            subtitle: Text(l.s('بعد كل أذان كامل، يصلك إشعار بنص الدعاء', 'After every full adhan you get the du\'a text')),
            value: s.dua,
            onChanged: (v) async {
              await ref.read(settingsProvider.notifier).update((x) => x.copyWith(dua: v));
              await NotificationService.reschedule(ref.read(settingsProvider));
            },
          ),
          FutureBuilder<String>(
              future: NotificationService.loadDuaText(),
              builder: (_, snap) => Text(snap.data ?? '', style: TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.9, color: t.gold))),
          const SizedBox(height: 6),
          Text(l.s('البخاري (حديث جابر) - النص من حصن المسلم. تسجيل صوتي بصوت الشيخ الشعراوي غير مضاف بعد (لا يوجد ترخيص واضح).',
              'Bukhari (Jabir) - text from Hisn al-Muslim. A Sheikh Shaarawi recording is not added yet (no clear licence).'),
              style: TextStyle(fontSize: 12, color: t.text2)),
        ])),
      ]),
    );
  }
}
