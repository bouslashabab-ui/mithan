import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../services/audio_loader.dart';
import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../prayer/prayer_engine.dart';
import '../../services/data_repo.dart';
import '../../services/hijri_util.dart';
import '../../services/notification_service.dart';
import '../../services/prayer_service.dart';
import '../../widgets/common.dart';
import '../qibla_screen.dart';
import '../prayer_screen.dart' show methodLabel, PrayerNotifScreen, AdhanLibraryScreen;

class PrayerScreenClassic extends ConsumerStatefulWidget {
  const PrayerScreenClassic({super.key});
  @override
  ConsumerState<PrayerScreenClassic> createState() => _PrayerScreenClassicState();
}

class _PrayerScreenClassicState extends ConsumerState<PrayerScreenClassic> {
  int dayShift = 0;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final now = ref.watch(nowProvider).value ?? DateTime.now().toUtc();
    final base = PrayerService.todayCivil(s, now);
    final civil = base.add(Duration(days: dayShift));
    final day = PrayerService.forDate(s, civil);
    final next = computeNext(s, now);
    final h = toHijri(civil, offset: s.hijriOffset);
    String num(String x) => l.ar ? toArabicDigits(x) : x;
    final m = methodLabel(s.method, l);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('أوقات الصلاة', 'Prayer times'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(onPressed: () => setState(() => dayShift--), icon: Icon(l.rtl ? Icons.chevron_right : Icons.chevron_left)),
          Column(children: [
            Text('${l.s(weekdaysAr[civil.weekday - 1], weekdaysEn[civil.weekday - 1])} ${num('${civil.day}/${civil.month}/${civil.year}')}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${num('${h.day}')} ${l.s(hijriMonthsAr[h.month - 1], hijriMonthsEn[h.month - 1])} ${num('${h.year}')}', style: TextStyle(color: t.text2, fontSize: 12)),
          ]),
          IconButton(onPressed: () => setState(() => dayShift++), icon: Icon(l.rtl ? Icons.chevron_left : Icons.chevron_right)),
        ]),
        if (dayShift != 0) TextButton(onPressed: () => setState(() => dayShift = 0), child: Text(l.s('اليوم', 'Today'))),
        MCard(
          child: Column(children: [
            for (var i = 0; i < 6; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                    border: i < 5 ? Border(bottom: BorderSide(color: t.text2.withValues(alpha: 0.12))) : null,
                    color: dayShift == 0 && next.index == i ? t.gold.withValues(alpha: 0.12) : null),
                child: Row(children: [
                  SizedBox(width: 90, child: Text(l.s(prayerNamesAr[i], prayerNamesEn[i]), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                  Expanded(child: Text(fmt12(day.wall(day.times.all[i]), ar: l.ar), style: TextStyle(fontSize: 18, color: t.gold, fontWeight: FontWeight.w800))),
                  if (i != 1)
                    IconButton(
                      icon: Icon(_icon(s.notif[fiveIdx.indexOf(i)]), color: t.text2),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrayerNotifScreen(initial: fiveIdx.indexOf(i)))),
                    ),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _info(l.s('الموقع', 'Location'), s.cityName, t),
          _info(l.s('طريقة الحساب', 'Method'), m, t),
          _info(l.s('المذهب (العصر)', 'Asr'), s.hanafi ? l.s('حنفي', 'Hanafi') : l.s('جمهور', 'Standard'), t),
          _info(l.s('المنطقة الزمنية', 'Time zone'), s.tzName.isEmpty ? l.s('الجهاز', 'Device') : s.tzName, t),
        ])),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen())),
              icon: const Icon(Icons.explore), label: Text(l.s('اتجاه القبلة', 'Qibla')))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdhanLibraryScreen())),
              icon: const Icon(Icons.library_music), label: Text(l.s('مكتبة الأذان', 'Adhan library')))),
        ]),
      ]),
    );
  }

  IconData _icon(PrayerNotif p) => !p.adhan && p.mode == 'silent'
      ? Icons.notifications_off_outlined
      : p.mode == 'vibrate' ? Icons.vibration : p.mode == 'tone' ? Icons.notifications_active_outlined : p.mode == 'silent' ? Icons.notifications_off_outlined : Icons.volume_up_outlined;

  Widget _info(String a, String b, dynamic t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Expanded(child: Text(a, style: TextStyle(color: t.text2))), Text(b, style: const TextStyle(fontWeight: FontWeight.w600))]));
}

