import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../services/audio_loader.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../prayer/prayer_engine.dart';
import '../services/data_repo.dart';
import '../services/hijri_util.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'iqama_screen.dart';
import 'qibla_screen.dart';

class PrayerScreen extends ConsumerStatefulWidget {
  const PrayerScreen({super.key});
  @override
  ConsumerState<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends ConsumerState<PrayerScreen> {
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
    const dim = Color(0xFF9AA7BC);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('أوقات الصلاة', 'Prayer times'), style: TextStyle(fontFamily: l.ar ? 'Amiri' : 'Cairo', fontSize: 24, color: t.gold, fontWeight: FontWeight.w700))),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(onPressed: () => setState(() => dayShift--), icon: Icon(l.rtl ? Icons.chevron_right : Icons.chevron_left)),
          Column(children: [
            Text('${l.s(weekdaysAr[civil.weekday - 1], weekdaysEn[civil.weekday - 1])} ${num('${civil.day}/${civil.month}/${civil.year}')}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${num('${h.day}')} ${l.s(hijriMonthsAr[h.month - 1], hijriMonthsEn[h.month - 1])} ${num('${h.year}')}', style: const TextStyle(color: dim, fontSize: 12)),
          ]),
          IconButton(onPressed: () => setState(() => dayShift++), icon: Icon(l.rtl ? Icons.chevron_left : Icons.chevron_right)),
        ]),
        if (dayShift != 0) TextButton(onPressed: () => setState(() => dayShift = 0), child: Text(l.s('اليوم', 'Today'))),
        const SizedBox(height: 6),
        for (var i = 0; i < 6; i++)
          Builder(builder: (_) {
            final isNext = dayShift == 0 && next.index == i;
            return GestureDetector(
              onTap: i == 1 ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrayerNotifScreen(initial: fiveIdx.indexOf(i)))),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: isNext ? null : t.card,
                  gradient: isNext ? const LinearGradient(colors: [Color(0xFF3A3220), Color(0xFF1C2A44)]) : null,
                  border: Border.all(color: isNext ? t.gold.withValues(alpha: .7) : t.gold.withValues(alpha: .12)),
                ),
                child: Row(children: [
                  Container(width: 42, height: 42,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: t.gold.withValues(alpha: isNext ? .25 : .1)),
                      child: Icon(i == 1 ? Icons.wb_twilight : Icons.mosque_outlined, color: t.gold, size: 22)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.s(prayerNamesAr[i], prayerNamesEn[i]),
                        style: TextStyle(fontFamily: l.ar ? 'Amiri' : 'Cairo', fontSize: 22, fontWeight: FontWeight.w700, color: isNext ? t.gold : Colors.white)),
                    if (isNext) Text(l.s('القادمة', 'Next'), style: const TextStyle(fontSize: 11, color: Color(0xFFB8C2D3))),
                  ])),
                  Text(fmt12(day.wall(day.times.all[i]), ar: l.ar), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: isNext ? t.gold : Colors.white)),
                  const SizedBox(width: 10),
                  if (i != 1) Icon(_icon(s.notif[fiveIdx.indexOf(i)]), color: t.gold, size: 22) else const SizedBox(width: 22),
                ]),
              ),
            );
          }),
        const SizedBox(height: 4),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _info(l.s('الموقع', 'Location'), s.cityName, t),
          _info(l.s('طريقة الحساب', 'Method'), m, t),
          _info(l.s('المذهب (العصر)', 'Asr'), s.hanafi ? l.s('حنفي', 'Hanafi') : l.s('جمهور', 'Standard'), t),
          _info(l.s('المنطقة الزمنية', 'Time zone'), s.tzName.isEmpty ? l.s('الجهاز', 'Device') : s.tzName, t),
        ])),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IqamaDuaScreen())),
            icon: const Icon(Icons.record_voice_over_outlined), label: Text(l.s('الإقامة والدعاء بعد الأذان', 'Iqama and du\'a after adhan'))),
        const SizedBox(height: 10),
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

String methodLabel(String id, L l) {
  final m = methodById(id);
  return l.s(m.nameAr, m.nameEn);
}

/// Per-prayer notification settings (mode, sound, before reminder, after reminder) with live preview.
class PrayerNotifScreen extends ConsumerStatefulWidget {
  final int initial;
  const PrayerNotifScreen({super.key, this.initial = 0});
  @override
  ConsumerState<PrayerNotifScreen> createState() => _PrayerNotifScreenState();
}

class _PrayerNotifScreenState extends ConsumerState<PrayerNotifScreen> {
  late int idx = widget.initial;

  Future<void> _set(PrayerNotif Function(PrayerNotif) f) async {
    final s = ref.read(settingsProvider);
    final n = [...s.notif];
    n[idx] = f(n[idx]);
    await ref.read(settingsProvider.notifier).update((x) => x.copyWith(notif: n));
    await NotificationService.reschedule(ref.read(settingsProvider));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final pn = s.notif[idx];
    return Scaffold(
      appBar: AppBar(title: Text(l.s('إعدادات التنبيه', 'Alert settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                    label: Text(l.s(prayerNamesAr[fiveIdx[i]], prayerNamesEn[fiveIdx[i]])),
                    selected: idx == i, onSelected: (_) => setState(() => idx = i)),
              ),
          ]),
        ),
        SectionTitle(l.s('نوع التنبيه', 'Alert type')),
        MCard(child: Column(children: [
          for (final e in [
            ('adhan', l.s('أذان كامل', 'Full adhan'), Icons.volume_up),
            ('tone', l.s('نغمة قصيرة', 'Short tone'), Icons.notifications_active),
            ('vibrate', l.s('اهتزاز فقط', 'Vibrate only'), Icons.vibration),
            ('silent', l.s('صامت (إشعار فقط)', 'Silent'), Icons.notifications_off),
          ])
            RadioListTile<String>(
              value: e.$1, groupValue: pn.mode, activeColor: t.gold,
              title: Text(e.$2), secondary: Icon(e.$3),
              onChanged: (v) => _set((p) => p.copyWith(mode: v)),
            ),
        ])),
        if (pn.mode == 'adhan') ...[
          SectionTitle(l.s('صوت الأذان', 'Adhan voice')),
          MCard(
            onTap: () async {
              final id = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => AdhanLibraryScreen(pick: effectiveAdhan(idx, pn.sound).id, prayer: idx)));
              if (id != null) _set((p) => p.copyWith(sound: id));
            },
            child: Row(children: [
              const Icon(Icons.library_music),
              const SizedBox(width: 12),
              Expanded(child: Text(l.s(effectiveAdhan(idx, pn.sound).ar, effectiveAdhan(idx, pn.sound).en))),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ],
        SectionTitle(l.s('تذكير قبل الصلاة', 'Reminder before prayer')),
        MCard(child: Wrap(spacing: 8, children: [
          for (final m in [0, 5, 10, 15])
            ChoiceChip(
                label: Text(m == 0 ? l.s('بدون', 'Off') : l.s('$m دقيقة', '$m min')),
                selected: pn.before == m, onSelected: (_) => _set((p) => p.copyWith(before: m))),
        ])),
        SectionTitle(l.s('الإقامة والدعاء بعد الأذان', 'Iqama and du\'a after adhan')),
        MCard(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IqamaDuaScreen())),
          child: Row(children: [
            const Icon(Icons.record_voice_over_outlined),
            const SizedBox(width: 12),
            Expanded(child: Text(pn.iqama == 0
                ? l.s('الإقامة: بدون - الدعاء: ${s.dua ? 'مفعّل' : 'متوقف'}', 'Iqama: off')
                : l.s('الإقامة بعد ${pn.iqama} دقيقة - الدعاء: ${s.dua ? 'مفعّل' : 'متوقف'}', 'Iqama ${pn.iqama} min after'))),
            const Icon(Icons.chevron_right),
          ]),
        ),
        SectionTitle(l.s('تذكير بعد الأذان', 'Reminder after adhan')),
        MCard(child: Wrap(spacing: 8, children: [
          for (final m in [0, 10, 15, 20])
            ChoiceChip(
                label: Text(m == 0 ? l.s('بدون', 'Off') : l.s('$m دقيقة', '$m min')),
                selected: pn.remind == m, onSelected: (_) => _set((p) => p.copyWith(remind: m))),
        ])),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            await NotificationService.requestPermission();
            await NotificationService.preview(s, pn, k: idx);
          },
          icon: const Icon(Icons.play_arrow),
          label: Text(l.s('جرّب التنبيه الآن', 'Preview alert now')),
        ),
      ]),
    );
  }
}

/// Adhan library: preview every bundled voice offline; optionally returns a pick.
class AdhanLibraryScreen extends ConsumerStatefulWidget {
  final String? pick;
  final int? prayer; // 0 = Fajr ... 4 = Isha: list only the voices that fit this prayer
  const AdhanLibraryScreen({super.key, this.pick, this.prayer});
  @override
  ConsumerState<AdhanLibraryScreen> createState() => _AdhanLibraryScreenState();
}

class _AdhanLibraryScreenState extends ConsumerState<AdhanLibraryScreen> {
  AudioPlayer get _p => AppAudio.player;
  String? playing;

  @override
  void dispose() {
    _p.stop();
    super.dispose();
  }

  Future<void> _pick(String id) async {
    await _p.stop();
    if (mounted) Navigator.pop(context, id);
  }


  Future<void> _toggle(AdhanSound a) async {
    if (playing == a.id) {
      await _p.stop();
      setState(() => playing = null);
      return;
    }
    try {
      await _p.stop();
      if (mounted) setState(() => playing = null);
      await _p.setAudioSource(await assetFileSource(a.asset));
      await _p.setVolume(ref.read(settingsProvider).volume);
      setState(() => playing = a.id);
      await _p.play();
      if (mounted && playing == a.id) setState(() => playing = null);
    } catch (e) {
      if (mounted) {
        setState(() => playing = null);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${context.l.s('تعذر تشغيل الصوت', 'Could not play audio')}: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.s('مكتبة الأذان', 'Adhan library'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        MCard(child: Row(children: [
          const Icon(Icons.volume_up),
          Expanded(child: Slider(value: s.volume, onChanged: (v) {
            ref.read(settingsProvider.notifier).update((x) => x.copyWith(volume: v));
            _p.setVolume(v);
          })),
        ])),
        const SizedBox(height: 8),
        if (widget.prayer != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
                widget.prayer == 0
                    ? l.s('أصوات الفجر فقط (فيها "الصلاة خير من النوم")', 'Fajr voices only (with "prayer is better than sleep")')
                    : l.s('أصوات هذه الصلاة (بدون "الصلاة خير من النوم" لأنها للفجر فقط)', 'Voices for this prayer (no Fajr phrase)'),
                style: TextStyle(fontSize: 12, color: t.text2)),
          ),
        for (final a in (widget.prayer == null ? adhanSounds : adhanVoicesFor(widget.prayer!)))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: MCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconButton(
                    icon: Icon(playing == a.id ? Icons.stop_circle : Icons.play_circle, size: 34, color: t.gold),
                    onPressed: () => _toggle(a)),
                title: Text(l.s(a.ar, a.en), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(a.credit, style: TextStyle(fontSize: 11, color: t.text2)),
                trailing: widget.pick != null
                    ? (widget.pick == a.id ? Icon(Icons.check_circle, color: t.gold) : TextButton(onPressed: () => _pick(a.id), child: Text(l.s('اختيار', 'Use'))))
                    : null,
              ),
            ),
          ),
      ]),
    );
  }
}
