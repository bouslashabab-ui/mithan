import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/data_repo.dart';
import '../services/db.dart';
import '../services/hijri_util.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'shell.dart';
import 'qibla_screen.dart';
import 'tasbih_screen.dart';
import 'calendar_screen.dart';
import 'quran_screen.dart';
import '../widgets/royal.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Map<int, int> status = {};
  int quranToday = 0;
  String _day = '';

  Future<void> _load(String day) async {
    _day = day;
    final st = await DB.prayerStatusFor(day);
    final q = await DB.quranToday(day);
    if (mounted) setState(() { status = st; quranToday = q; });
  }

  // ignore: unused_element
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

    final dayStart = next.index == 0 ? null : today.times.all[next.index - 1];
    final prev = dayStart ?? today.times.all[0].subtract(const Duration(hours: 6));
    final span = next.at.difference(prev).inSeconds;
    final ringVal = span <= 0 ? 0.0 : (1 - left.inSeconds / span).clamp(0.0, 1.0);
    final gold = t.gold, gold2 = t.gold2;
    const dim = Color(0xFF9AA7BC);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold.withValues(alpha: .6)),
                  gradient: LinearGradient(colors: [gold.withValues(alpha: .25), Colors.transparent])),
              child: Icon(Icons.nightlight_round, color: gold, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.s('السلام عليكم', 'Assalamu alaikum'),
                    style: TextStyle(fontFamily: 'Amiri', color: gold, fontSize: 26, fontWeight: FontWeight.w700, height: 1.2)),
                Text('$hijriStr  ·  ${s.cityName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: dim, fontSize: 12.5)),
              ]),
            ),
            IconButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarScreen())),
                icon: const Icon(Icons.calendar_month_outlined, color: Color(0xFFC9D1DE))),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 22, 14, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B2F50), Color(0xFF101C31)]),
              border: Border.all(color: gold.withValues(alpha: .35)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .4), blurRadius: 28, offset: const Offset(0, 14))],
            ),
            child: Column(children: [
              SizedBox(
                width: 224, height: 224,
                child: Stack(alignment: Alignment.center, children: [
                  CustomPaint(size: const Size(224, 224), painter: GoldRing(ringVal, [gold2, gold, const Color(0xFFFFE9B0), gold2], Colors.white12, stroke: 9)),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(l.s('الصلاة القادمة', 'Next prayer'), style: const TextStyle(fontSize: 12.5, color: dim)),
                    Text(nextName, style: TextStyle(fontFamily: l.ar ? 'Amiri' : 'Cairo', fontSize: 44, color: gold, fontWeight: FontWeight.w700, height: 1.15)),
                    Text(l.ar ? toArabicDigits(fmtDur(left)) : fmtDur(left),
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w300, letterSpacing: 2, fontFeatures: [FontFeature.tabularFigures()])),
                    Text(l.s('متبقي', 'remaining'), style: const TextStyle(fontSize: 11.5, color: dim)),
                  ]),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                for (final i in [0, 1, 2, 3, 4, 5])
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(color: i == next.index ? gold : Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(16)),
                      child: Column(children: [
                        Text(l.s(prayerNamesAr[i], prayerNamesEn[i]), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == next.index ? const Color(0xFF0A1220) : const Color(0xFFB8C2D3))),
                        const SizedBox(height: 3),
                        FittedBox(fit: BoxFit.scaleDown, child: Text(fmt12(today.wall(today.times.all[i]), ar: l.ar).split(' ').first,
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: i == next.index ? const Color(0xFF0A1220) : Colors.white))),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 10),
              Text(gregStr, style: const TextStyle(color: dim, fontSize: 11.5)),
            ]),
          ),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _tile(context, Icons.explore_outlined, l.s('القبلة', 'Qibla'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen()))),
            _tile(context, Icons.fingerprint, l.s('التسبيح', 'Tasbih'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbihScreen()))),
            _tile(context, Icons.wb_sunny_outlined, l.s('أذكار الصباح', 'Morning'), () => ref.read(tabProvider.notifier).set(3)),
            _tile(context, Icons.menu_book_outlined, l.s('المصحف', 'Quran'), () => ref.read(tabProvider.notifier).set(2)),
          ]),
          const SizedBox(height: 16),
          MCard(
            onTap: () => ref.read(tabProvider.notifier).set(2),
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: gold.withValues(alpha: .14), shape: BoxShape.circle), child: Icon(Icons.menu_book_rounded, color: gold)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.s('وِردك اليوم من القرآن', "Today's Quran"), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: (quranToday / 20).clamp(0.0, 1.0), minHeight: 6, color: gold, backgroundColor: Colors.white12)),
                const SizedBox(height: 4),
                Text(l.s('قرأت ${toArabicDigits('$quranToday')} آية اليوم', 'You read $quranToday ayahs today'), style: const TextStyle(fontSize: 11.5, color: dim)),
              ])),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => openLastRead(context),
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(gradient: LinearGradient(colors: [gold, gold2]), borderRadius: BorderRadius.circular(16)),
                    child: Text(l.s('أكمل', 'Continue'), style: const TextStyle(color: Color(0xFF0A1220), fontWeight: FontWeight.w800))),
              ),
            ]),
          ),
          if (s.trackerEnabled) ...[
            SectionTitle(l.s('متابعة الصلاة', 'Prayer tracker'), trailing: Text(num('$done/5'), style: TextStyle(color: t.text2))),
            MCard(
              child: Column(children: [
                LinearProgressIndicator(value: done / 5, minHeight: 8, borderRadius: BorderRadius.circular(8), color: t.gold, backgroundColor: Colors.white12),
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
                          backgroundColor: status[i] == 1 ? t.success : Colors.white10,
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

  Widget _tile(BuildContext c, IconData ic, String label, VoidCallback f) {
    final t = mt(c);
    return GestureDetector(
      onTap: f,
      child: SizedBox(
        width: 74,
        child: Column(children: [
          Container(
            width: 68, height: 68,
            decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: t.gold.withValues(alpha: .18))),
            child: Icon(ic, color: t.gold, size: 28),
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFFC9D1DE))),
        ]),
      ),
    );
  }
}
