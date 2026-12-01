import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/data_repo.dart';
import '../services/db.dart';
import '../services/hijri_util.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class RamadanScreen extends ConsumerStatefulWidget {
  const RamadanScreen({super.key});
  @override
  ConsumerState<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends ConsumerState<RamadanScreen> {
  Set<String> fasts = {};
  final gold = TextEditingController(), savings = TextEditingController();
  String zakat = '';
  int khatmaDays = 30;

  @override
  void initState() {
    super.initState();
    DB.fastingDays().then((v) => mounted ? setState(() => fasts = v) : null);
    DB.getKv('khatma_days').then((v) => v != null && mounted ? setState(() => khatmaDays = int.tryParse(v) ?? 30) : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final now = ref.watch(nowProvider).value ?? DateTime.now().toUtc();
    final today = PrayerService.todayCivil(s, now);
    final h = toHijri(today, offset: s.hijriOffset);
    final inRamadan = h.month == 9;
    final ry = (h.month > 9) ? h.year + 1 : h.year;
    final start = fromHijri(ry, 9, 1, offset: s.hijriOffset);
    final len = hijriMonthLength(ry, 9);
    final daysTo = start.difference(today).inDays;
    final day = PrayerService.forDate(s, today);
    final next = computeNext(s, now);
    String n(int v) => l.ar ? toArabicDigits('$v') : '$v';
    final fajr = day.times.fajr, mag = day.times.maghrib;
    final toIftar = mag.difference(now);
    final toSuhoor = (now.isBefore(fajr) ? fajr : PrayerService.forDate(s, today.add(const Duration(days: 1))).times.fajr).difference(now);
    final fastedCount = [for (var d = 1; d <= len; d++) DB.dayKey(fromHijri(ry, 9, d, offset: s.hijriOffset))].where(fasts.contains).length;
    final perDay = (6236 / khatmaDays).ceil();
    return Scaffold(
      appBar: AppBar(title: Text(l.s('وضع رمضان', 'Ramadan mode'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(colors: [Color(0xFF1B1B4B), Color(0xFF0E5E4B)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(children: [
            const Icon(Icons.nights_stay, color: Color(0xFFFFE2A8), size: 40),
            const SizedBox(height: 8),
            Text(inRamadan ? l.s('رمضان كريم - اليوم ${n(h.day)}', 'Ramadan Kareem - day ${h.day}') : l.s('بعد ${n(daysTo)} يوم على رمضان', '$daysTo days until Ramadan'), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            if (!inRamadan) Text('${n(start.day)}/${n(start.month)}/${n(start.year)} (${l.s('تقريباً', 'approx.')})', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: MCard(child: Column(children: [
            Text(l.s('السحور (الفجر)', 'Suhoor (Fajr)'), style: TextStyle(color: t.text2, fontSize: 12)),
            Text(fmt12(day.wall(fajr), ar: l.ar), style: TextStyle(color: t.gold, fontSize: 22, fontWeight: FontWeight.w800)),
            Text(l.s('متبقي ${l.ar ? toArabicDigits(fmtDur(toSuhoor)) : fmtDur(toSuhoor)}', 'in ${fmtDur(toSuhoor)}'), style: TextStyle(color: t.text2, fontSize: 11)),
          ]))),
          const SizedBox(width: 10),
          Expanded(child: MCard(child: Column(children: [
            Text(l.s('الإفطار (المغرب)', 'Iftar (Maghrib)'), style: TextStyle(color: t.text2, fontSize: 12)),
            Text(fmt12(day.wall(mag), ar: l.ar), style: TextStyle(color: t.gold, fontSize: 22, fontWeight: FontWeight.w800)),
            Text(toIftar.isNegative ? l.s('حان وقت الإفطار', 'Iftar time passed') : l.s('متبقي ${l.ar ? toArabicDigits(fmtDur(toIftar)) : fmtDur(toIftar)}', 'in ${fmtDur(toIftar)}'), style: TextStyle(color: t.text2, fontSize: 11)),
          ]))),
        ]),
        const SizedBox(height: 4),
        Text(l.s('الصلاة القادمة: ${prayerNamesAr[next.index]}', 'Next prayer: ${prayerNamesEn[next.index]}'), textAlign: TextAlign.center, style: TextStyle(color: t.text2, fontSize: 12)),
        SectionTitle(l.s('تتبع الصيام', 'Fasting tracker'), trailing: Text('${n(fastedCount)}/${n(len)}', style: TextStyle(color: t.text2))),
        MCard(child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (var d = 1; d <= len; d++) () {
            final g = fromHijri(ry, 9, d, offset: s.hijriOffset);
            final k = DB.dayKey(g);
            final on = fasts.contains(k);
            return GestureDetector(
              onTap: () async { await DB.toggleFasting(k); final f = await DB.fastingDays(); setState(() => fasts = f); },
              child: Container(width: 40, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? t.success : t.bg2, borderRadius: BorderRadius.circular(12), border: g == today ? Border.all(color: t.gold, width: 2) : null),
                child: Text(n(d), style: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : t.text2))),
            );
          }(),
        ])),
        SectionTitle(l.s('خطة الختمة', 'Khatmah planner')),
        MCard(child: Column(children: [
          Wrap(spacing: 8, children: [
            for (final v in [15, 30, 60, 90])
              ChoiceChip(label: Text(l.s('${n(v)} يوم', '$v days')), selected: khatmaDays == v, onSelected: (_) { setState(() => khatmaDays = v); DB.setKv('khatma_days', '$v'); }),
          ]),
          const SizedBox(height: 8),
          Text(l.s('≈ ${n(perDay)} آية يومياً (≈ ${n((604 / khatmaDays).ceil())} صفحة)', '≈ $perDay ayahs/day (≈ ${(604 / khatmaDays).ceil()} pages)'), style: TextStyle(color: t.gold, fontWeight: FontWeight.w800)),
        ])),
        SectionTitle(l.s('حاسبة الزكاة', 'Zakat calculator')),
        MCard(child: Column(children: [
          TextField(controller: gold, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.s('سعر جرام الذهب عيار 24 (بعملتك)', 'Price of 1g gold 24k (your currency)'))),
          const SizedBox(height: 8),
          TextField(controller: savings, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.s('إجمالي المدخرات الحالية (بعملتك)', 'Total savings (your currency)'))),
          const SizedBox(height: 8),
          FilledButton(onPressed: () {
            final g = double.tryParse(gold.text.replaceAll(',', '.')) ?? 0, sv = double.tryParse(savings.text.replaceAll(',', '.')) ?? 0;
            if (g <= 0) { setState(() => zakat = l.s('أدخل سعر الذهب', 'Enter the gold price')); return; }
            final nisab = g * 85;
            setState(() => zakat = sv >= nisab
                ? l.s('النصاب ${nisab.toStringAsFixed(0)}. زكاتك المستحقة (٢٫٥٪ بعد مرور حول): ${(sv * 0.025).toStringAsFixed(2)}', 'Nisab ${nisab.toStringAsFixed(0)}. Zakat due (2.5% after one lunar year): ${(sv * 0.025).toStringAsFixed(2)}')
                : l.s('المدخرات أقل من النصاب (${nisab.toStringAsFixed(0)}) فلا زكاة.', 'Savings are below nisab (${nisab.toStringAsFixed(0)}): no zakat due.'));
          }, child: Text(l.s('احسب', 'Calculate'))),
          if (zakat.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(zakat, style: TextStyle(color: t.gold, fontWeight: FontWeight.w700))),
          Text(l.s('النصاب = ٨٥ جرام ذهب. تقدير للمساعدة، راجع أهل العلم في حالتك.', 'Nisab = 85 g gold. An estimate only; consult a scholar for your case.'), style: TextStyle(color: t.text2, fontSize: 11)),
        ])),
      ]),
    );
  }
}
