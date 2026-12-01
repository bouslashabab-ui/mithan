import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart' show PlayerState;
import 'package:share_plus/share_plus.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/data_repo.dart';
import '../services/db.dart';
import '../services/prayer_service.dart';
import '../services/quran_audio.dart';
import '../widgets/common.dart';

String _ar(BuildContext c, int n) => c.l.ar ? toArabicDigits('$n') : '$n';

String stripMarks(String s) => s
    .replaceAll(RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه');

Future<void> openLastRead(BuildContext context) async {
  final h = await DB.history();
  int s = 1, a = 1;
  if (h.isNotEmpty) {
    s = h.first['surah'] as int;
    a = h.first['ayah'] as int;
  }
  await QuranRepo.loadIndex();
  if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, ayah: a)));
}

class QuranHome extends ConsumerStatefulWidget {
  const QuranHome({super.key});
  @override
  ConsumerState<QuranHome> createState() => _QuranHomeState();
}

class _QuranHomeState extends ConsumerState<QuranHome> with SingleTickerProviderStateMixin {
  late final TabController _tc = TabController(length: 4, vsync: this);
  Set<int> favs = {};
  List<Map<String, Object?>> marks = [], hist = [];
  String q = '';
  final _ctl = TextEditingController();

  Future<void> _reload() async {
    final f = await DB.favSurahs();
    final m = await DB.bookmarks();
    final h = await DB.history();
    if (mounted) setState(() { favs = f; marks = m; hist = h; });
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _open(int s, [int a = 1]) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, ayah: a)));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final idx = ref.watch(quranIndexProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.s('القرآن الكريم', 'Holy Quran')),
        actions: [IconButton(icon: const Icon(Icons.search), onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const QuranSearchScreen()));
          _reload();
        })],
        bottom: TabBar(controller: _tc, indicatorColor: t.gold, labelColor: t.gold, unselectedLabelColor: t.text2, tabs: [
          Tab(text: l.s('السور', 'Surahs')), Tab(text: l.s('الأجزاء', 'Juz')),
          Tab(text: l.s('المحفوظات', 'Saved')), Tab(text: l.s('السجل', 'History')),
        ]),
      ),
      body: idx.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => TabBarView(controller: _tc, children: [
          Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _ctl, onChanged: (v) => setState(() => q = v),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.filter_list), hintText: l.s('ابحث عن سورة', 'Find a surah')),
              ),
            ),
            Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 20), children: [
              for (final s in list.where((s) => q.isEmpty || stripMarks(s.ar).contains(stripMarks(q)) || s.en.toLowerCase().contains(q.toLowerCase()) || '${s.n}' == q))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: MCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    onTap: () => _open(s.n),
                    child: Row(children: [
                      SizedBox(width: 40, height: 40, child: Stack(alignment: Alignment.center, children: [
                        CustomPaint(size: const Size(40, 40), painter: StarPainter(t.gold.withValues(alpha: 0.6), stroke: 1.2)),
                        Text(_ar(context, s.n), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ])),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.ar ? 'سورة ${s.ar}' : '${s.en} · ${s.meaning}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 19, fontWeight: FontWeight.w700)),
                        Text('${s.type == 'Meccan' ? l.s('مكية', 'Meccan') : l.s('مدنية', 'Medinan')} · ${_ar(context, s.count)} ${l.s('آية', 'ayahs')}', style: TextStyle(color: t.text2, fontSize: 12)),
                      ])),
                      IconButton(
                        icon: Icon(favs.contains(s.n) ? Icons.star : Icons.star_border, color: t.gold),
                        onPressed: () async { await DB.toggleFavSurah(s.n); _reload(); },
                      ),
                    ]),
                  ),
                ),
            ])),
          ]),
          ListView(padding: const EdgeInsets.all(12), children: [
            for (final j in QuranRepo.juz)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: MCard(
                  onTap: () => _open(j.surah, j.ayah),
                  child: Row(children: [
                    Text('${l.s('الجزء', 'Juz')} ${_ar(context, j.juz)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text('${QuranRepo.info(j.surah).ar} ${_ar(context, j.ayah)}', style: TextStyle(color: t.text2, fontFamily: 'Amiri', fontSize: 16)),
                  ]),
                ),
              ),
          ]),
          marks.isEmpty && favs.isEmpty
              ? Center(child: Text(l.s('لا توجد محفوظات بعد', 'Nothing saved yet'), style: TextStyle(color: t.text2)))
              : ListView(padding: const EdgeInsets.all(12), children: [
                  if (favs.isNotEmpty) SectionTitle(l.s('السور المفضلة', 'Favourite surahs')),
                  for (final n in favs)
                    ListTile(title: Text(list[n - 1].ar, style: const TextStyle(fontFamily: 'Amiri', fontSize: 20)), leading: Icon(Icons.star, color: t.gold), onTap: () => _open(n)),
                  if (marks.isNotEmpty) SectionTitle(l.s('العلامات', 'Bookmarks')),
                  for (final m in marks)
                    ListTile(
                      leading: Icon(Icons.bookmark, color: t.gold),
                      title: Text('${list[(m['surah'] as int) - 1].ar} - ${_ar(context, m['ayah'] as int)}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 19)),
                      onTap: () => _open(m['surah'] as int, m['ayah'] as int),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await DB.toggleBookmark(m['g'] as int, m['surah'] as int, m['ayah'] as int); _reload(); }),
                    ),
                ]),
          hist.isEmpty
              ? Center(child: Text(l.s('لا يوجد سجل قراءة', 'No reading history'), style: TextStyle(color: t.text2)))
              : ListView(padding: const EdgeInsets.all(12), children: [
                  Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: () async { await DB.clearHistory(); _reload(); }, child: Text(l.s('مسح السجل', 'Clear')))),
                  for (final h in hist)
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: Text('${list[(h['surah'] as int) - 1].ar} - ${_ar(context, h['ayah'] as int)}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 19)),
                      onTap: () => _open(h['surah'] as int, h['ayah'] as int),
                    ),
                ]),
        ]),
      ),
    );
  }
}

class ReaderScreen extends ConsumerStatefulWidget {
  final int surah, ayah;
  const ReaderScreen({super.key, required this.surah, this.ayah = 1});
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late int surah = widget.surah;
  SurahData? data;
  Set<int> marks = {};
  final _sc = ScrollController();
  final Map<int, GlobalKey> _keys = {};
  int? playingAyah;
  StreamSubscription? _sub;
  double? dl;
  bool downloaded = false;
  int counted = 0;

  @override
  void initState() {
    super.initState();
    _load(widget.ayah);
    _sub = QuranAudio.player.currentIndexStream.listen((i) {
      if (i != null && QuranAudio.currentSurah == surah && mounted) {
        setState(() => playingAyah = i + 1);
        final k = _keys[i + 1];
        if (k?.currentContext != null) Scrollable.ensureVisible(k!.currentContext!, duration: const Duration(milliseconds: 400), alignment: 0.2);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load(int ayah) async {
    final d = await QuranRepo.surah(surah);
    final m = await DB.bookmarkedSet();
    final dn = await QuranAudio.isDownloaded(ref.read(settingsProvider).reciter, surah);
    if (!mounted) return;
    setState(() { data = d; marks = m; downloaded = dn; });
    await DB.addHistory(surah, ayah);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final k = _keys[ayah];
      if (ayah > 1 && k?.currentContext != null) Scrollable.ensureVisible(k!.currentContext!, alignment: 0.1);
    });
  }

  Future<void> _countRead(int ayah) async {
    if (ayah > counted) {
      await DB.addQuranAyahs(DB.dayKey(PrayerService.todayCivil(ref.read(settingsProvider))), ayah - counted);
      counted = ayah;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final night = s.quranNight;
    final bg = night ? const Color(0xFF000000) : (t.dark ? t.bg : const Color(0xFFFBF6E9));
    final fg = night ? const Color(0xFFE8D9A8) : (t.dark ? t.text : const Color(0xFF1A1A1A));
    final info = QuranRepo.info(surah);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(info.ar, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22)),
        actions: [
          IconButton(icon: const Icon(Icons.text_fields), onPressed: () => _fontSheet(context)),
          IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _menu(context)),
        ],
      ),
      body: data == null
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _sc,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              itemCount: data!.ayahs.length + 2,
              itemBuilder: (c, i) {
                if (i == 0) {
                  return Column(children: [
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(border: Border.all(color: t.gold.withValues(alpha: 0.5)), borderRadius: BorderRadius.circular(16)),
                      width: double.infinity,
                      child: Column(children: [
                        Text('سورة ${info.ar}', style: TextStyle(fontFamily: 'Amiri', fontSize: 28, color: t.gold)),
                        Text('${info.en} · ${info.meaning}', style: TextStyle(color: t.text2, fontSize: 12)),
                      ]),
                    ),
                    if (surah != 1 && surah != 9)
                      Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ', style: TextStyle(fontFamily: s.quranFontFamily, fontSize: s.quranFont, color: fg))),
                  ]);
                }
                if (i == data!.ayahs.length + 1) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      if (surah > 1) OutlinedButton(onPressed: () => _go(surah - 1), child: Text(l.s('السورة السابقة', 'Previous'))),
                      if (surah < 114) FilledButton(onPressed: () => _go(surah + 1), child: Text(l.s('السورة التالية', 'Next'))),
                    ]),
                  );
                }
                final a = data!.ayahs[i - 1];
                _keys[a.n] ??= GlobalKey();
                final marked = marks.contains(a.g);
                final isPlay = playingAyah == a.n && QuranAudio.currentSurah == surah;
                return VisibilityDetector2(
                  onSeen: () => _countRead(a.n),
                  child: InkWell(
                    key: _keys[a.n],
                    onTap: () => _ayahSheet(context, a),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: isPlay ? t.gold.withValues(alpha: 0.15) : null, borderRadius: BorderRadius.circular(12)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(text: a.text),
                            TextSpan(text: ' \u06DD${_ar(context, a.n).replaceAll(RegExp('[0-9]'), '')}${l.ar ? '' : a.n} ', style: TextStyle(color: t.gold, fontSize: s.quranFont * 0.8)),
                            if (marked) WidgetSpan(child: Icon(Icons.bookmark, size: 18, color: t.gold)),
                            if (a.sajda) WidgetSpan(child: Text(' ۩ ', style: TextStyle(color: t.gold, fontSize: s.quranFont))),
                          ]),
                          textAlign: TextAlign.justify, textDirection: TextDirection.rtl,
                          style: TextStyle(fontFamily: s.quranFontFamily, fontSize: s.quranFont, height: 2.0, color: fg),
                        ),
                        if (s.showTranslation) Padding(padding: const EdgeInsets.only(top: 6), child: Text(a.tr, style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 14, height: 1.5), textDirection: TextDirection.ltr)),
                        if (s.showTafsir) Padding(padding: const EdgeInsets.only(top: 6), child: Text(a.tf, style: TextStyle(color: t.text2, fontSize: 14, height: 1.7), textDirection: TextDirection.rtl)),
                        Divider(color: t.gold.withValues(alpha: 0.15)),
                      ]),
                    ),
                  ),
                );
              },
            ),
      bottomSheet: _player(context),
    );
  }

  Future<void> _go(int n) async {
    setState(() { surah = n; data = null; counted = 0; playingAyah = null; });
    await _load(1);
    if (_sc.hasClients) _sc.jumpTo(0);
  }

  Widget? _player(BuildContext context) {
    final t = mt(context);
    final l = context.l;
    return StreamBuilder<PlayerState>(
      stream: QuranAudio.player.playerStateStream,
      builder: (c, snap) {
        final active = QuranAudio.currentSurah == surah;
        final playing = (snap.data?.playing ?? false) && active;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: t.bg2, border: Border(top: BorderSide(color: t.gold.withValues(alpha: 0.2)))),
          child: SafeArea(
            top: false,
            child: Row(children: [
              IconButton(iconSize: 40, color: t.gold, icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
                  onPressed: () async {
                    final s = ref.read(settingsProvider);
                    if (!active) {
                      await QuranAudio.playSurah(s.reciter, surah, speed: s.playSpeed, volume: s.volume);
                    } else if (playing) {
                      await QuranAudio.player.pause();
                    } else {
                      QuranAudio.player.play();
                    }
                  }),
              if (active) IconButton(icon: const Icon(Icons.skip_previous), onPressed: () => QuranAudio.player.seekToPrevious()),
              if (active) IconButton(icon: const Icon(Icons.skip_next), onPressed: () => QuranAudio.player.seekToNext()),
              if (active) IconButton(icon: const Icon(Icons.stop), onPressed: () async { await QuranAudio.stop(); setState(() => playingAyah = null); }),
              Expanded(child: Text(reciters.firstWhere((r) => r.id == ref.read(settingsProvider).reciter, orElse: () => reciters.first).let(l), overflow: TextOverflow.ellipsis, style: TextStyle(color: t.text2, fontSize: 12))),
              if (dl != null) SizedBox(width: 60, child: LinearProgressIndicator(value: dl)),
              IconButton(icon: const Icon(Icons.tune), onPressed: () => _audioSheet(context)),
            ]),
          ),
        );
      },
    );
  }

  void _audioSheet(BuildContext context) {
    final l = context.l;
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (c) => Consumer(builder: (c, ref, _) {
      final s = ref.watch(settingsProvider);
      return SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
        Text(l.s('القارئ', 'Reciter'), style: const TextStyle(fontWeight: FontWeight.w800)),
        for (final r in reciters)
          RadioListTile<String>(
              value: r.id, groupValue: s.reciter, title: Text(r.let(l)),
              onChanged: (v) async {
                await ref.read(settingsProvider.notifier).update((x) => x.copyWith(reciter: v));
                final dn = await QuranAudio.isDownloaded(v!, surah);
                if (mounted) setState(() => downloaded = dn);
              }),
        Text(l.s('السرعة', 'Speed'), style: const TextStyle(fontWeight: FontWeight.w800)),
        Wrap(spacing: 8, children: [
          for (final v in [0.75, 1.0, 1.25, 1.5])
            ChoiceChip(label: Text('${v}x'), selected: s.playSpeed == v, onSelected: (_) {
              ref.read(settingsProvider.notifier).update((x) => x.copyWith(playSpeed: v));
              QuranAudio.player.setSpeed(v);
            }),
        ]),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: Icon(downloaded ? Icons.delete_outline : Icons.download),
          label: Text(downloaded ? l.s('حذف التحميل (متاح بدون إنترنت)', 'Remove offline copy') : l.s('تحميل السورة للاستماع بدون إنترنت', 'Download surah for offline')),
          onPressed: () async {
            Navigator.pop(c);
            if (downloaded) {
              await QuranAudio.deleteDownload(s.reciter, surah);
              setState(() => downloaded = false);
              return;
            }
            setState(() => dl = 0);
            final ok = await QuranAudio.download(s.reciter, surah, (p) { if (mounted) setState(() => dl = p); });
            if (mounted) {
              setState(() { dl = null; downloaded = ok; });
              toast(context, ok ? l.s('تم التحميل', 'Downloaded') : l.s('فشل التحميل - تأكد من الإنترنت', 'Download failed - check internet'));
            }
          },
        ),
      ]));
    }));
  }

  void _fontSheet(BuildContext context) {
    final l = context.l;
    showModalBottomSheet(context: context, builder: (c) => Consumer(builder: (c, ref, _) {
      final s = ref.watch(settingsProvider);
      final n = ref.read(settingsProvider.notifier);
      return SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
        Text(l.s('حجم الخط', 'Font size')),
        Slider(min: 20, max: 48, value: s.quranFont, onChanged: (v) => n.update((x) => x.copyWith(quranFont: v))),
        Wrap(spacing: 8, children: [
          for (final f in [('AmiriQuran', 'أميري قرآن'), ('Amiri', 'أميري'), ('Cairo', 'القاهرة')])
            ChoiceChip(label: Text(f.$2), selected: s.quranFontFamily == f.$1, onSelected: (_) => n.update((x) => x.copyWith(quranFontFamily: f.$1))),
        ]),
        SwitchListTile(title: Text(l.s('الترجمة (Sahih International)', 'Translation (Sahih International)')), value: s.showTranslation, onChanged: (v) => n.update((x) => x.copyWith(showTranslation: v))),
        SwitchListTile(title: Text(l.s('التفسير الميسر', 'Tafsir al-Muyassar')), value: s.showTafsir, onChanged: (v) => n.update((x) => x.copyWith(showTafsir: v))),
        SwitchListTile(title: Text(l.s('وضع القراءة الليلي', 'Night reading mode')), value: s.quranNight, onChanged: (v) => n.update((x) => x.copyWith(quranNight: v))),
      ]));
    }));
  }

  void _menu(BuildContext context) {
    final l = context.l;
    showModalBottomSheet(context: context, builder: (c) => SafeArea(child: ListView(shrinkWrap: true, children: [
      ListTile(leading: const Icon(Icons.list), title: Text(l.s('الانتقال إلى آية', 'Go to ayah')), onTap: () async {
        Navigator.pop(c);
        final ctl = TextEditingController();
        final v = await showDialog<int>(context: context, builder: (d) => AlertDialog(
          title: Text(l.s('رقم الآية', 'Ayah number')),
          content: TextField(controller: ctl, keyboardType: TextInputType.number),
          actions: [TextButton(onPressed: () => Navigator.pop(d, int.tryParse(ctl.text)), child: Text(l.s('اذهب', 'Go')))],
        ));
        if (v != null && v >= 1 && v <= data!.ayahs.length) {
          final k = _keys[v];
          if (k?.currentContext != null) Scrollable.ensureVisible(k!.currentContext!, alignment: 0.1);
        }
      }),
      ListTile(leading: const Icon(Icons.star_border), title: Text(l.s('إضافة السورة للمفضلة', 'Favourite this surah')), onTap: () async { Navigator.pop(c); await DB.toggleFavSurah(surah); }),
    ])));
  }

  void _ayahSheet(BuildContext context, Ayah a) {
    final l = context.l;
    final info = QuranRepo.info(surah);
    final share = '${a.text} \u06DD\n(${info.ar} - ${a.n})\n\n${a.tr}';
    showModalBottomSheet(context: context, builder: (c) => SafeArea(child: ListView(shrinkWrap: true, children: [
      Padding(padding: const EdgeInsets.all(14), child: Text('${info.ar} - ${a.n}', style: const TextStyle(fontWeight: FontWeight.w800))),
      ListTile(leading: const Icon(Icons.play_arrow), title: Text(l.s('استماع من هذه الآية', 'Play from this ayah')), onTap: () async {
        Navigator.pop(c);
        final s = ref.read(settingsProvider);
        await QuranAudio.playSurah(s.reciter, surah, fromAyah: a.n, speed: s.playSpeed, volume: s.volume);
      }),
      ListTile(leading: Icon(marks.contains(a.g) ? Icons.bookmark_remove : Icons.bookmark_add), title: Text(marks.contains(a.g) ? l.s('إزالة العلامة', 'Remove bookmark') : l.s('إضافة علامة', 'Bookmark')), onTap: () async {
        Navigator.pop(c);
        await DB.toggleBookmark(a.g, surah, a.n);
        final m = await DB.bookmarkedSet();
        setState(() => marks = m);
      }),
      ListTile(leading: const Icon(Icons.translate), title: Text(l.s('الترجمة', 'Translation')), subtitle: Text(a.tr), onTap: () {}),
      ListTile(leading: const Icon(Icons.copy), title: Text(l.s('نسخ', 'Copy')), onTap: () { Clipboard.setData(ClipboardData(text: share)); Navigator.pop(c); toast(context, l.s('تم النسخ', 'Copied')); }),
      ListTile(leading: const Icon(Icons.share), title: Text(l.s('مشاركة', 'Share')), onTap: () { Navigator.pop(c); SharePlus.instance.share(ShareParams(text: share)); }),
    ])));
  }
}

extension on Reciter {
  String let(L l) => l.s(ar, en);
}

/// Calls [onSeen] once when the child is first built (i.e. scrolled into the viewport).
class VisibilityDetector2 extends StatefulWidget {
  final Widget child;
  final VoidCallback onSeen;
  const VisibilityDetector2({super.key, required this.child, required this.onSeen});
  @override
  State<VisibilityDetector2> createState() => _VD2State();
}

class _VD2State extends State<VisibilityDetector2> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onSeen());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({super.key});
  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _Hit {
  final int surah, ayah;
  final String text, tr;
  _Hit(this.surah, this.ayah, this.text, this.tr);
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  List<_Hit> hits = [];
  bool busy = false;
  String last = '';

  Future<void> _search(String q) async {
    q = q.trim();
    if (q.length < 2) return;
    setState(() { busy = true; last = q; });
    await QuranRepo.loadIndex();
    final nq = stripMarks(q);
    final lq = q.toLowerCase();
    final out = <_Hit>[];
    for (var n = 1; n <= 114 && out.length < 100; n++) {
      final d = await QuranRepo.surah(n);
      for (final a in d.ayahs) {
        if (stripMarks(a.text).contains(nq) || a.tr.toLowerCase().contains(lq)) {
          out.add(_Hit(n, a.n, a.text, a.tr));
          if (out.length >= 100) break;
        }
      }
    }
    if (mounted) setState(() { hits = out; busy = false; });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('بحث في القرآن', 'Search the Quran'))),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          autofocus: true, textInputAction: TextInputAction.search, onSubmitted: _search,
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.s('كلمة عربية أو إنجليزية', 'Arabic or English word')),
        )),
        if (busy) const LinearProgressIndicator(),
        if (!busy && last.isNotEmpty && hits.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(l.s('لا نتائج', 'No results'), style: TextStyle(color: t.text2))),
        Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
          for (final h in hits)
            Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: MCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: h.surah, ayah: h.ayah))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${QuranRepo.info(h.surah).ar} - ${h.ayah}', style: TextStyle(color: t.gold, fontWeight: FontWeight.w700, fontSize: 12)),
                const SizedBox(height: 4),
                Text(h.text, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.8)),
                Text(h.tr, style: TextStyle(color: t.text2, fontSize: 12)),
              ]),
            )),
        ])),
      ]),
    );
  }
}
