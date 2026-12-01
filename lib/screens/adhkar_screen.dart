import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/data_repo.dart';
import '../services/db.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'tasbih_screen.dart';

class AdhkarHome extends ConsumerStatefulWidget {
  const AdhkarHome({super.key});
  @override
  ConsumerState<AdhkarHome> createState() => _AdhkarHomeState();
}

class _AdhkarHomeState extends ConsumerState<AdhkarHome> {
  String q = '';
  String bucket = 'all';

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final data = ref.watch(adhkarProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('الأذكار', 'Adhkar')), actions: [
        IconButton(icon: const Icon(Icons.fingerprint), tooltip: l.s('المسبحة', 'Tasbih'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbihScreen()))),
      ]),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (d) {
          final quick = [
            ('morning', Icons.wb_sunny_outlined), ('evening', Icons.nights_stay_outlined),
            ('sleep', Icons.bedtime_outlined), ('prayer', Icons.mosque_outlined),
          ];
          final chapters = d.chapters.where((c) =>
              (bucket == 'all' || c.bucket == bucket) &&
              (q.isEmpty || stripQ(c.title).contains(stripQ(q)) || c.items.any((i) => stripQ(i.text).contains(stripQ(q))))).toList();
          return ListView(padding: const EdgeInsets.all(14), children: [
            Row(children: [
              for (final qk in quick) ...[
                Expanded(child: MCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onTap: () {
                    final ch = d.chapters.where((c) => c.bucket == qk.$1).toList();
                    if (ch.isNotEmpty) Navigator.push(context, MaterialPageRoute(builder: (_) => AdhkarReader(chapters: ch, title: l.s(d.buckets.firstWhere((b) => b.id == qk.$1).ar, d.buckets.firstWhere((b) => b.id == qk.$1).en))));
                  },
                  child: Column(children: [
                    Icon(qk.$2, color: t.gold),
                    const SizedBox(height: 4),
                    Text(l.s(d.buckets.firstWhere((b) => b.id == qk.$1).ar.replaceFirst('أذكار ', ''), d.buckets.firstWhere((b) => b.id == qk.$1).en), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                )),
                const SizedBox(width: 8),
              ]
            ]),
            const SizedBox(height: 12),
            TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.s('ابحث في الأذكار', 'Search adhkar'))),
            const SizedBox(height: 8),
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
              Padding(padding: const EdgeInsets.all(3), child: ChoiceChip(label: Text(l.s('الكل', 'All')), selected: bucket == 'all', onSelected: (_) => setState(() => bucket = 'all'))),
              for (final b in d.buckets)
                Padding(padding: const EdgeInsets.all(3), child: ChoiceChip(label: Text(l.s(b.ar, b.en)), selected: bucket == b.id, onSelected: (_) => setState(() => bucket = b.id))),
            ])),
            Padding(padding: const EdgeInsets.only(top: 8), child: MCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdhkarReader(chapters: [d.quranic], title: d.quranic.title))),
              child: Row(children: [Icon(Icons.auto_stories, color: t.gold), const SizedBox(width: 12), Text(d.quranic.title, style: const TextStyle(fontWeight: FontWeight.w700))]),
            )),
            Padding(padding: const EdgeInsets.only(top: 8), child: MCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdhkarFavs())),
              child: Row(children: [Icon(Icons.favorite, color: t.gold), const SizedBox(width: 12), Text(l.s('المفضلة', 'Favourites'), style: const TextStyle(fontWeight: FontWeight.w700))]),
            )),
            const SizedBox(height: 8),
            for (final c in chapters)
              Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: MCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdhkarReader(chapters: [c], title: c.title))),
                child: Row(children: [
                  Expanded(child: Text(c.title, style: const TextStyle(fontFamily: 'Amiri', fontSize: 18, fontWeight: FontWeight.w700))),
                  Text('${c.items.length}', style: TextStyle(color: t.text2)),
                ]),
              )),
          ]);
        },
      ),
    );
  }
}

String stripQ(String s) => s
    .replaceAll(RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه');

class AdhkarFavs extends ConsumerStatefulWidget {
  const AdhkarFavs({super.key});
  @override
  ConsumerState<AdhkarFavs> createState() => _AdhkarFavsState();
}

class _AdhkarFavsState extends ConsumerState<AdhkarFavs> {
  Set<String> favs = {};
  @override
  void initState() {
    super.initState();
    DB.adhkarFavs().then((v) => mounted ? setState(() => favs = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(adhkarProvider).value;
    final l = context.l;
    if (d == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final items = [for (final c in [...d.chapters, d.quranic]) ...c.items.where((i) => favs.contains(i.id))];
    return AdhkarReader(chapters: [Chapter('fav', l.s('المفضلة', 'Favourites'), items)], title: l.s('المفضلة', 'Favourites'));
  }
}

class AdhkarReader extends ConsumerStatefulWidget {
  final List<Chapter> chapters;
  final String title;
  const AdhkarReader({super.key, required this.chapters, required this.title});
  @override
  ConsumerState<AdhkarReader> createState() => _AdhkarReaderState();
}

class _AdhkarReaderState extends ConsumerState<AdhkarReader> {
  Map<String, int> prog = {};
  Set<String> favs = {};
  late String day;

  @override
  void initState() {
    super.initState();
    day = DB.dayKey(PrayerService.todayCivil(ref.read(settingsProvider)));
    _load();
  }

  Future<void> _load() async {
    final p = await DB.adhkarProgress(day);
    final f = await DB.adhkarFavs();
    if (mounted) setState(() { prog = p; favs = f; });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final s = ref.watch(settingsProvider);
    final items = [for (final c in widget.chapters) ...c.items];
    final done = items.where((i) => (prog[i.id] ?? 0) >= i.count).length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontSize: 15)), actions: [
        IconButton(icon: const Icon(Icons.restart_alt), tooltip: l.s('إعادة العدّ', 'Reset'), onPressed: () async {
          for (final i in items) { await DB.setAdhkarCount(day, i.id, 0); }
          _load();
        }),
      ]),
      body: items.isEmpty
          ? Center(child: Text(l.s('لا يوجد شيء هنا', 'Nothing here'), style: TextStyle(color: t.text2)))
          : Column(children: [
              LinearProgressIndicator(value: items.isEmpty ? 0 : done / items.length, color: t.gold, backgroundColor: t.bg2),
              Expanded(child: ListView(padding: const EdgeInsets.all(14), children: [
                for (final i in items) _card(i, s, l, t),
              ])),
            ]),
    );
  }

  Widget _card(Zikr i, AppSettings s, L l, dynamic t) {
    final c = prog[i.id] ?? 0;
    final fin = c >= i.count;
    final fav = favs.contains(i.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: MCard(
        color: fin ? t.success.withValues(alpha: 0.15) : null,
        onTap: () async {
          if (fin) return;
          if (s.haptics) HapticFeedback.selectionClick();
          await DB.setAdhkarCount(day, i.id, c + 1);
          if (c + 1 == i.count && s.haptics) HapticFeedback.mediumImpact();
          _load();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(i.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, height: 2)),
          const SizedBox(height: 8),
          if (i.ref.isNotEmpty) Text(i.ref, style: TextStyle(color: t.text2, fontSize: 11)),
          Row(children: [
            IconButton(icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: t.gold), onPressed: () async { await DB.toggleAdhkarFav(i.id); _load(); }),
            IconButton(icon: const Icon(Icons.copy, size: 20), onPressed: () { Clipboard.setData(ClipboardData(text: i.text)); toast(context, l.s('تم النسخ', 'Copied')); }),
            IconButton(icon: const Icon(Icons.share, size: 20), onPressed: () => SharePlus.instance.share(ShareParams(text: i.text))),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: fin ? t.success : t.gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
              child: Text(fin ? '✓' : '${l.ar ? toArabicDigits('$c') : c} / ${l.ar ? toArabicDigits('${i.count}') : i.count}', style: TextStyle(fontWeight: FontWeight.w800, color: fin ? Colors.white : t.gold)),
            ),
          ]),
        ]),
      ),
    );
  }
}
