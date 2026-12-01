import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/db.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class TrackerScreen extends ConsumerStatefulWidget {
  const TrackerScreen({super.key});
  @override
  ConsumerState<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends ConsumerState<TrackerScreen> {
  int range = 7;
  Map<String, int> perDay = {}; // day -> prayers done
  Map<int, int> perPrayer = {};
  int streak = 0, best = 0;
  Map<int, int> todaySt = {};

  Future<void> _load() async {
    final s = ref.read(settingsProvider);
    final today = PrayerService.todayCivil(s);
    final from = today.subtract(Duration(days: range - 1));
    final rows = await DB.prayerLogRange(DB.dayKey(from), DB.dayKey(today));
    final pd = <String, int>{};
    final pp = <int, int>{};
    for (final r in rows) {
      if (r['status'] == 1) {
        pd[r['day'] as String] = (pd[r['day'] as String] ?? 0) + 1;
        pp[r['prayer'] as int] = (pp[r['prayer'] as int] ?? 0) + 1;
      }
    }
    // streak over last 365 days: days with all five
    final all = await DB.prayerLogRange(DB.dayKey(today.subtract(const Duration(days: 365))), DB.dayKey(today));
    final cnt = <String, int>{};
    for (final r in all) {
      if (r['status'] == 1) cnt[r['day'] as String] = (cnt[r['day'] as String] ?? 0) + 1;
    }
    var cur = 0, bst = 0, run = 0;
    for (var i = 365; i >= 0; i--) {
      final k = DB.dayKey(today.subtract(Duration(days: i)));
      if ((cnt[k] ?? 0) >= 5) {
        run++;
        if (run > bst) bst = run;
      } else {
        run = 0;
      }
    }
    for (var i = 0; i <= 365; i++) {
      final k = DB.dayKey(today.subtract(Duration(days: i)));
      if ((cnt[k] ?? 0) >= 5) {
        cur++;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    final ts = await DB.prayerStatusFor(DB.dayKey(today));
    if (mounted) setState(() { perDay = pd; perPrayer = pp; streak = cur; best = bst; todaySt = ts; });
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final today = PrayerService.todayCivil(s);
    String n(int v) => l.ar ? toArabicDigits('$v') : '$v';
    final bars = <BarChartGroupData>[];
    for (var i = 0; i < range; i++) {
      final d = today.subtract(Duration(days: range - 1 - i));
      bars.add(BarChartGroupData(x: i, barRods: [BarChartRodData(toY: (perDay[DB.dayKey(d)] ?? 0).toDouble(), color: t.gold, width: range > 14 ? 5 : 14, borderRadius: BorderRadius.circular(4))]));
    }
    final total = perDay.values.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('متابعة الصلاة', 'Prayer tracker')), actions: [
        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
          final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
            title: Text(l.s('مسح كل البيانات؟', 'Clear all tracker data?')),
            actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.s('إلغاء', 'Cancel'))), TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.s('مسح', 'Clear')))]));
          if (ok == true) { await DB.clearTracker(); _load(); }
        }),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        MCard(child: Column(children: [
          Text(l.s('اليوم', 'Today'), style: TextStyle(color: t.text2)),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            for (final i in fiveIdx) GestureDetector(
              onTap: () async {
                final c = todaySt[i] ?? 0;
                await DB.setPrayerStatus(DB.dayKey(today), i, c == 1 ? 0 : 1);
                _load();
              },
              child: Column(children: [
                CircleAvatar(radius: 22, backgroundColor: todaySt[i] == 1 ? t.success : t.bg2, child: Icon(todaySt[i] == 1 ? Icons.check : Icons.circle_outlined, color: todaySt[i] == 1 ? Colors.white : t.text2)),
                const SizedBox(height: 4),
                Text(l.s(prayerNamesAr[i], prayerNamesEn[i]), style: TextStyle(fontSize: 11, color: t.text2)),
              ]),
            ),
          ]),
        ])),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: MCard(child: Column(children: [Text(n(streak), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: t.gold)), Text(l.s('أيام متتالية', 'Day streak'), style: TextStyle(color: t.text2, fontSize: 12))]))),
          const SizedBox(width: 10),
          Expanded(child: MCard(child: Column(children: [Text(n(best), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: t.gold)), Text(l.s('أفضل سلسلة', 'Best streak'), style: TextStyle(color: t.text2, fontSize: 12))]))),
          const SizedBox(width: 10),
          Expanded(child: MCard(child: Column(children: [Text('${l.ar ? toArabicDigits('${(total * 100 / (range * 5)).round()}') : (total * 100 / (range * 5)).round()}%', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: t.gold)), Text(l.s('الالتزام', 'Completion'), style: TextStyle(color: t.text2, fontSize: 12))]))),
        ]),
        SectionTitle(l.s('الفترة', 'Range')),
        Row(children: [for (final r in [7, 30, 90]) Padding(padding: const EdgeInsets.all(3), child: ChoiceChip(label: Text(l.s('${n(r)} يوم', '$r days')), selected: range == r, onSelected: (_) { range = r; _load(); }))]),
        const SizedBox(height: 8),
        MCard(child: SizedBox(height: 200, child: BarChart(BarChartData(
          maxY: 5, minY: 0, gridData: const FlGridData(show: false), borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, interval: 1, reservedSize: 22, getTitlesWidget: (v, m) => Text('${v.toInt()}', style: TextStyle(color: t.text2, fontSize: 10)))),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20, interval: range > 14 ? (range / 6).ceilToDouble() : 1, getTitlesWidget: (v, m) {
              final d = today.subtract(Duration(days: range - 1 - v.toInt()));
              return Text('${d.day}', style: TextStyle(color: t.text2, fontSize: 10));
            })),
          ),
          barGroups: bars,
        )))),
        SectionTitle(l.s('حسب الصلاة', 'By prayer')),
        MCard(child: Column(children: [
          for (final i in fiveIdx) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
            SizedBox(width: 70, child: Text(l.s(prayerNamesAr[i], prayerNamesEn[i]))),
            Expanded(child: LinearProgressIndicator(value: (perPrayer[i] ?? 0) / range, color: t.gold, backgroundColor: t.bg2, minHeight: 8, borderRadius: BorderRadius.circular(8))),
            SizedBox(width: 44, child: Text('${n(perPrayer[i] ?? 0)}/${n(range)}', textAlign: TextAlign.end, style: TextStyle(color: t.text2, fontSize: 11))),
          ])),
        ])),
      ]),
    );
  }
}
