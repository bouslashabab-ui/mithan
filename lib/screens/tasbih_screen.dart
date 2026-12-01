import 'package:flutter/material.dart';
import '../widgets/royal.dart';
import 'package:flutter/services.dart';
import '../services/ui_sfx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/db.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class TasbihScreen extends ConsumerStatefulWidget {
  final int initial;
  const TasbihScreen({super.key, this.initial = 0});
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen> {
  static const phrases = [
    ('سُبْحَانَ اللَّهِ', 'SubhanAllah'),
    ('الْحَمْدُ لِلَّهِ', 'Alhamdulillah'),
    ('اللَّهُ أَكْبَرُ', 'Allahu Akbar'),
    ('لَا إِلَٰهَ إِلَّا اللَّهُ', 'La ilaha illa Allah'),
    ('أَسْتَغْفِرُ اللَّهَ', 'Astaghfirullah'),
    ('اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ', 'Salawat on the Prophet'),
  ];
  late int idx = widget.initial;
  int count = 0, target = 33;
  List<Map<String, Object?>> sessions = [];

  @override
  void initState() {
    super.initState();
    _hist();
  }

  Future<void> _hist() async {
    final h = await DB.tasbihSessions(limit: 10);
    if (mounted) setState(() => sessions = h);
  }

  Future<void> _save() async {
    if (count == 0) return;
    final day = DB.dayKey(PrayerService.todayCivil(ref.read(settingsProvider)));
    await DB.addTasbihSession(day, phrases[idx].$1, count, target);
    setState(() => count = 0);
    _hist();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final s = ref.watch(settingsProvider);
    String n(int v) => l.ar ? toArabicDigits('$v') : '$v';
    final prog = target == 0 ? 0.0 : (count % target) / target;
    return Scaffold(
      appBar: AppBar(title: Text(l.s('المسبحة', 'Tasbih'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (var i = 0; i < phrases.length; i++)
            Padding(padding: const EdgeInsets.all(3), child: ChoiceChip(label: Text(l.s(phrases[i].$1, phrases[i].$2)), selected: idx == i, onSelected: (_) async { await _save(); setState(() => idx = i); })),
        ])),
        const SizedBox(height: 20),
        Center(child: Text(phrases[idx].$1, style: TextStyle(fontFamily: 'Amiri', fontSize: 34, color: t.gold))),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: () {
              if (s.haptics) HapticFeedback.lightImpact();
              if (s.tasbihSound) SystemSound.play(SystemSoundType.click);
              UISfx.tap();
              setState(() => count++);
              if (target > 0 && count % target == 0 && s.haptics) HapticFeedback.heavyImpact();
            },
            child: SizedBox(width: 240, height: 240, child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: const Size(240, 240), painter: GoldRing(target == 0 ? 0 : (count > 0 && count % target == 0 ? 1 : prog), [t.gold2, t.gold, const Color(0xFFFFE9B0), t.gold2], Colors.white12, stroke: 10)),
              Container(width: 196, height: 196, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: t.gold.withValues(alpha: .3)), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B2F50), Color(0xFF101C31)]), boxShadow: t.shadow)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(n(count), style: TextStyle(fontSize: 64, fontWeight: FontWeight.w600, color: t.gold, height: 1.1)),
                if (target > 0) Text('/ ${n(target)}', style: TextStyle(color: t.text2)),
              ]),
            ])),
          ),
        ),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final v in [33, 99, 100, 0])
            Padding(padding: const EdgeInsets.all(3), child: ChoiceChip(label: Text(v == 0 ? l.s('حر', 'Free') : n(v)), selected: target == v, onSelected: (_) => setState(() => target = v))),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => count = 0), icon: const Icon(Icons.restart_alt), label: Text(l.s('تصفير', 'Reset')))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: Text(l.s('حفظ الجلسة', 'Save session')))),
        ]),
        if (sessions.isNotEmpty) SectionTitle(l.s('آخر الجلسات', 'Recent sessions')),
        for (final r in sessions)
          ListTile(dense: true, title: Text('${r['name']}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 17)), subtitle: Text('${r['day']}'), trailing: Text(n(r['count'] as int), style: TextStyle(color: t.gold, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}
