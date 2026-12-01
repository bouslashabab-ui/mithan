import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../services/data_repo.dart';
import '../../services/db.dart';
import '../../services/hijri_util.dart';
import '../../services/prayer_service.dart';
import '../../widgets/common.dart';
import '../shell.dart';
import '../qibla_screen.dart';
import '../tasbih_screen.dart';
import '../calendar_screen.dart';
import '../quran_screen.dart';

class HomeScreenClassic extends ConsumerStatefulWidget {
  const HomeScreenClassic({super.key});
  @override
  ConsumerState<HomeScreenClassic> createState() => _HomeScreenClassicState();
}

class _HomeScreenClassicState extends ConsumerState<HomeScreenClassic> {
  Map<int, int> status = {};
  int quranToday = 0;
  String _day = '';

  Future<void> _load(String day) async {
    _day = day;
    final st = await DB.prayerStatusFor(day);
    final q = await DB.quranToday(day);
    if (mounted) setState(() { status = st; quranToday = q; });
  }

  List<Color> _sky(int hour) {
    if (hour < 5) return const [Color(0xFF050B18), Color(0xFF0B1B33)];
    if (hour < 7) return const [Color(0xFF2A3B63), Color(0xFFE8A86B)];
    if (hour < 16) return const [Color(0xFF1F4E79), Color(0xFF6FA8D6)];
    if (hour < 18) return const [Color(0xFF2B4C7E), Color(0xFFE5A15E)];
    if (hour < 20) return const [Color(0xFF2B1B4A), Color(0xFFC96B5A)];
    return const [Color(0xFF07101F), Color(0xFF14284A)];
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final now = ref.watch(nowProvider).value ?? DateTime.now().toUtc();
    final next = computeNext(s, now);
    final today = PrayerService.today(s, now);
    final civil = today.date;
    final key = DB.dayKey(civil);
    if (key != _day) _load(key);
    final h = toHijri(civil, offset: s.hijriOffset);
    final wallNow = today.wall(now);
    final left = next.at.difference(now);
    final nextName = l.s(prayerNamesAr[next.index], prayerNamesEn[next.index]);
    final done = status.values.where((v) => v == 1).length;
    final upcoming = upcomingOccasions(civil, offset: s.hijriOffset, limit: 1);

    String num(String x) => l.ar ? toArabicDigits(x) : x;
    final hijriStr = '${num('${h.day}')} ${l.s(hijriMonthsAr[h.month - 1], hijriMonthsEn[h.month - 1])} ${num('${h.year}')}';
    final gregStr = '${l.s(weekdaysAr[civil.weekday - 1], weekdaysEn[civil.weekday - 1])}، ${num('${civil.day}')} ${l.s(gregMonthsAr[civil.month - 1], gregMonthsEn[civil.month - 1])} ${num('${civil.year}')}';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.s('السلام عليكم', 'Assalamu alaikum'), style: TextStyle(color: t.gold, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('$hijriStr  ·  ${s.cityName}', style: TextStyle(color: t.text2, fontSize: 13)),
              ]),
            ),
            IconButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarScreen())),
                icon: const Icon(Icons.calendar_month_outlined)),
          ]),
          const SizedBox(height: 10),
          // Next prayer card with time-of-day sky
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28), boxShadow: t.shadow,
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _sky(wallNow.hour)),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              Text(l.s('الصلاة القادمة', 'Next prayer'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              Text(nextName, style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
              Text(fmt12(next.day.wall(next.at), ar: l.ar), style: const TextStyle(color: Color(0xFFFFE2A8), fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text(l.ar ? toArabicDigits(fmtDur(left)) : fmtDur(left),
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w300, letterSpacing: 2, fontFeatures: [FontFeature.tabularFigures()])),
              Text(l.s('متبقي', 'remaining'), style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 8),
              Text(gregStr, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          SectionTitle(l.s('صلوات اليوم', "Today's prayers")),
          MCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Column(children: [
              for (final i in [0, 1, 2, 3, 4, 5]) _row(context, i, today, next, s, l, t),
            ]),
          ),
          if (s.trackerEnabled) ...[
            SectionTitle(l.s('متابعة الصلاة', 'Prayer tracker'), trailing: Text(num('$done/5'), style: TextStyle(color: t.text2))),
            MCard(
              child: Column(children: [
                LinearProgressIndicator(value: done / 5, minHeight: 8, borderRadius: BorderRadius.circular(8), color: t.gold, backgroundColor: t.bg2),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (final i in fiveIdx)
                    GestureDetector(
                      onTap: () async {
                        final cur = status[i] ?? 0;
                        await DB.setPrayerStatus(key, i, cur == 1 ? 0 : 1);
                        _load(key);
                      },
                      child: Column(children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: status[i] == 1 ? t.success : t.bg2,
                          child: Icon(status[i] == 1 ? Icons.check : Icons.circle_outlined, size: 20, color: status[i] == 1 ? Colors.white : t.text2),
                        ),
                        const SizedBox(height: 4),
                        Text(l.s(prayerNamesAr[i], prayerNamesEn[i]), style: TextStyle(fontSize: 11, color: t.text2)),
                      ]),
                    ),
                ]),
              ]),
            ),
          ],
          SectionTitle(l.s('اختصارات', 'Shortcuts')),
          Row(children: [
            _tile(context, Icons.explore_outlined, l.s('القبلة', 'Qibla'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen()))),
            const SizedBox(width: 10),
            _tile(context, Icons.fingerprint, l.s('التسبيح', 'Tasbih'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbihScreen()))),
            const SizedBox(width: 10),
            _tile(context, Icons.wb_sunny_outlined, l.s('أذكار الصباح', 'Morning'), () => ref.read(tabProvider.notifier).set(3)),
          ]),
          SectionTitle(l.s('وِرد القرآن اليوم', "Today's Quran")),
          MCard(
            onTap: () => ref.read(tabProvider.notifier).set(2),
            child: Row(children: [
              Icon(Icons.menu_book_rounded, color: t.gold),
              const SizedBox(width: 12),
              Expanded(child: Text(l.s('قرأت ${toArabicDigits('$quranToday')} آية اليوم', 'You read $quranToday ayahs today'), style: const TextStyle(fontWeight: FontWeight.w600))),
              FilledButton(onPressed: () => openLastRead(context), child: Text(l.s('أكمل القراءة', 'Continue'))),
            ]),
          ),
          if (upcoming.isNotEmpty) ...[
            SectionTitle(l.s('مناسبة قادمة', 'Upcoming occasion')),
            MCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarScreen())),
              child: Row(children: [
                Icon(Icons.event, color: t.gold),
                const SizedBox(width: 12),
                Expanded(child: Text(l.s(upcoming.first.o.ar, upcoming.first.o.en), style: const TextStyle(fontWeight: FontWeight.w600))),
                Text(l.s('بعد ${toArabicDigits('${upcoming.first.days}')} يوم', 'in ${upcoming.first.days} d'), style: TextStyle(color: t.text2)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _row(BuildContext c, int i, PrayerDay day, NextPrayer next, AppSettings s, L l, dynamic t) {
    final isNext = next.index == i;
    final time = fmt12(day.wall(day.times.all[i]), ar: l.ar);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: isNext ? t.gold.withValues(alpha: 0.14) : null, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(i == 1 ? Icons.wb_twilight : Icons.mosque_outlined, size: 20, color: isNext ? t.gold : t.text2),
        const SizedBox(width: 12),
        Expanded(child: Text(l.s(prayerNamesAr[i], prayerNamesEn[i]), style: TextStyle(fontWeight: isNext ? FontWeight.w800 : FontWeight.w600, color: isNext ? t.gold : t.text))),
        Text(time, style: TextStyle(fontWeight: FontWeight.w700, color: isNext ? t.gold : t.text)),
      ]),
    );
  }

  Widget _tile(BuildContext c, IconData ic, String label, VoidCallback f) {
    final t = mt(c);
    return Expanded(
      child: MCard(
        onTap: f,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(children: [Icon(ic, color: t.gold, size: 28), const SizedBox(height: 6), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))]),
      ),
    );
  }
}
