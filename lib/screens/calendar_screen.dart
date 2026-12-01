import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/db.dart';
import '../services/hijri_util.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  int? hy, hm;
  Set<String> fasts = {};
  DateTime? sel;

  @override
  void initState() {
    super.initState();
    DB.fastingDays().then((v) => mounted ? setState(() => fasts = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final today = PrayerService.todayCivil(s);
    final th = toHijri(today, offset: s.hijriOffset);
    final y = hy ?? th.year, m = hm ?? th.month;
    final len = hijriMonthLength(y, m);
    final first = fromHijri(y, m, 1, offset: s.hijriOffset);
    final lead = (first.weekday + 1) % 7; // Saturday-first grid
    String n(int v) => l.ar ? toArabicDigits('$v') : '$v';
    final days = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];
    final daysEn = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];
    final selDate = sel ?? today;
    final sh = toHijri(selDate, offset: s.hijriOffset);
    final occ = occasionOn(sh.month, sh.day);
    final hint = fastingHint(selDate, sh);
    final key = DB.dayKey(selDate);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('التقويم الهجري', 'Hijri calendar'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(icon: Icon(l.rtl ? Icons.chevron_right : Icons.chevron_left), onPressed: () => setState(() { hm = m == 1 ? 12 : m - 1; hy = m == 1 ? y - 1 : y; })),
          Column(children: [
            Text('${l.s(hijriMonthsAr[m - 1], hijriMonthsEn[m - 1])} ${n(y)}', style: TextStyle(color: t.gold, fontSize: 20, fontWeight: FontWeight.w800)),
            Text('${l.s(gregMonthsAr[first.month - 1], gregMonthsEn[first.month - 1])} ${n(first.year)}', style: TextStyle(color: t.text2, fontSize: 12)),
          ]),
          IconButton(icon: Icon(l.rtl ? Icons.chevron_left : Icons.chevron_right), onPressed: () => setState(() { hm = m == 12 ? 1 : m + 1; hy = m == 12 ? y + 1 : y; })),
        ]),
        MCard(child: Column(children: [
          Row(children: [for (var i = 0; i < 7; i++) Expanded(child: Center(child: Text(l.ar ? days[i] : daysEn[i], style: TextStyle(color: t.text2, fontSize: 12))))]),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < lead; i++) const SizedBox(),
              for (var d = 1; d <= len; d++) _cell(d, y, m, s, t, today, n),
            ],
          ),
        ])),
        SectionTitle(l.s('اليوم المحدد', 'Selected day')),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${n(sh.day)} ${l.s(hijriMonthsAr[sh.month - 1], hijriMonthsEn[sh.month - 1])} ${n(sh.year)}  ·  ${n(selDate.day)}/${n(selDate.month)}/${n(selDate.year)}', style: const TextStyle(fontWeight: FontWeight.w800)),
          if (occ != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(l.s(occ.ar, occ.en), style: TextStyle(color: t.gold, fontWeight: FontWeight.w700))),
          if (hint != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(hint, style: TextStyle(color: t.text2))),
          SwitchListTile(
            contentPadding: EdgeInsets.zero, title: Text(l.s('صمت هذا اليوم', 'I fasted this day')), value: fasts.contains(key),
            onChanged: (_) async { await DB.toggleFasting(key); final f = await DB.fastingDays(); setState(() => fasts = f); },
          ),
        ])),
        SectionTitle(l.s('المناسبات القادمة', 'Upcoming occasions')),
        for (final u in upcomingOccasions(today, offset: s.hijriOffset, limit: 8))
          ListTile(
            dense: true, leading: Icon(u.o.kind == 'eid' ? Icons.celebration : u.o.kind == 'fast' ? Icons.no_food_outlined : Icons.star_outline, color: t.gold),
            title: Text(l.s(u.o.ar, u.o.en)),
            subtitle: Text('${n(u.date.day)}/${n(u.date.month)}/${n(u.date.year)}'),
            trailing: Text(u.days == 0 ? l.s('اليوم', 'Today') : l.s('${n(u.days)} يوم', '${u.days} d'), style: TextStyle(color: t.text2)),
          ),
        SectionTitle(l.s('تعديل التاريخ الهجري', 'Hijri date adjustment')),
        MCard(child: Row(children: [
          Expanded(child: Text(l.s('الحساب بالتقويم المحسوب (أم القرى). عدّل يوماً إذا اختلف الإعلان المحلي.', 'Calculated (Umm al-Qura). Adjust by a day if your local sighting differs.'), style: TextStyle(color: t.text2, fontSize: 12))),
          IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => ref.read(settingsProvider.notifier).update((x) => x.copyWith(hijriOffset: (x.hijriOffset - 1).clamp(-2, 2)))),
          Text(n(s.hijriOffset), style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => ref.read(settingsProvider.notifier).update((x) => x.copyWith(hijriOffset: (x.hijriOffset + 1).clamp(-2, 2)))),
        ])),
      ]),
    );
  }

  Widget _cell(int d, int y, int m, AppSettings s, dynamic t, DateTime today, String Function(int) n) {
    final g = fromHijri(y, m, d, offset: s.hijriOffset);
    final isToday = g == today;
    final isSel = sel != null && g == DateTime(sel!.year, sel!.month, sel!.day);
    final hasOcc = occasionOn(m, d) != null;
    final fasted = fasts.contains(DB.dayKey(g));
    return GestureDetector(
      onTap: () => setState(() => sel = g),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSel ? t.gold : isToday ? t.gold.withValues(alpha: 0.25) : null,
          borderRadius: BorderRadius.circular(12),
          border: hasOcc ? Border.all(color: t.gold, width: 1.2) : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(n(d), style: TextStyle(fontWeight: FontWeight.w700, color: isSel ? t.onGold : t.text)),
          Text('${g.day}', style: TextStyle(fontSize: 9, color: isSel ? t.onGold : t.text2)),
          if (fasted) Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: isSel ? t.onGold : t.success)),
        ]),
      ),
    );
  }
}
