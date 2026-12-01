import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'tasbih_screen.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});
  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  final AudioPlayer _p = AudioPlayer();
  String? playing;

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  Future<void> _play(ReminderSound r) async {
    try {
      await _p.stop();
      await _p.setAudioSource(AudioSource.asset(r.asset));
      setState(() => playing = r.id);
      await _p.play();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.l.s('تعذر تشغيل الصوت. حمّل أحدث نسخة من التطبيق', 'Could not play audio. Please install the latest build'))));
      }
    }
    if (mounted) setState(() => playing = null);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    final s = ref.watch(settingsProvider);
    final c = ref.watch(reminderProvider);
    final n = ref.read(reminderProvider.notifier);
    String num(int v) => l.ar ? toArabicDigits('$v') : '$v';
    return Scaffold(
      appBar: AppBar(title: Text(l.s('تذكير الصلاة على النبي والذكر', 'Salawat & dhikr reminders'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        MCard(child: Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.s('تفعيل التذكير الدوري', 'Enable periodic reminders'), style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(l.s('إشعار بنص من الأذكار الصحيحة على فترات تختارها', 'A notification with a verified text at the interval you choose'), style: const TextStyle(fontSize: 11)),
            value: c.enabled,
            onChanged: (v) async {
              if (v) {
                final ok = await NotificationService.requestPermission();
                if (!ok && context.mounted) toast(context, l.s('فعّل الإشعارات من إعدادات النظام', 'Enable notifications in system settings'));
                if (!await NotificationService.canExact()) await NotificationService.requestExact();
              }
              await n.update((x) => x.copyWith(enabled: v));
            },
          ),
        ])),
        SectionTitle(l.s('النوع', 'Type')),
        Wrap(spacing: 8, children: [
          for (final e in [('salawat', l.s('الصلاة على النبي ﷺ', 'Salawat')), ('dhikr', l.s('ذكر الله', 'Dhikr')), ('both', l.s('الاثنان', 'Both'))])
            ChoiceChip(label: Text(e.$2), selected: c.kind == e.$1, onSelected: (_) => n.update((x) => x.copyWith(kind: e.$1))),
        ]),
        SectionTitle(l.s('كل كم دقيقة', 'Every')),
        Wrap(spacing: 8, children: [
          for (final m in [15, 30, 45, 60, 90, 120, 180, 240])
            ChoiceChip(label: Text(m < 60 ? l.s('${num(m)} د', '$m min') : l.s('${num(m ~/ 60)}${m % 60 == 0 ? '' : '٫٥'} س', '${m / 60} h')), selected: c.interval == m, onSelected: (_) => n.update((x) => x.copyWith(interval: m))),
        ]),
        SectionTitle(l.s('ساعات التذكير', 'Active hours')),
        MCard(child: Column(children: [
          Row(children: [Expanded(child: Text(l.s('من', 'From'))), Text('${num(c.fromHour)}:00', style: TextStyle(color: t.gold, fontWeight: FontWeight.w800))]),
          Slider(min: 0, max: 23, divisions: 23, value: c.fromHour.toDouble(), onChanged: (v) => n.update((x) => x.copyWith(fromHour: v.round()))),
          Row(children: [Expanded(child: Text(l.s('إلى', 'To'))), Text('${num(c.toHour)}:00', style: TextStyle(color: t.gold, fontWeight: FontWeight.w800))]),
          Slider(min: 0, max: 23, divisions: 23, value: c.toHour.toDouble(), onChanged: (v) => n.update((x) => x.copyWith(toHour: v.round()))),
        ])),
        SectionTitle(l.s('صوت التنبيه', 'Reminder sound')),
        MCard(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
          RadioGroup<String>(
            groupValue: c.sound,
            onChanged: (v) => n.update((x) => x.copyWith(sound: v)),
            child: Column(children: [
              RadioListTile<String>(value: 'none', title: Text(l.s('بدون صوت', 'Silent')), secondary: const Icon(Icons.volume_off)),
              for (final r in reminderSounds)
                RadioListTile<String>(
                  value: r.id, title: Text(l.s(r.ar, r.en)),
                  secondary: IconButton(icon: Icon(playing == r.id ? Icons.stop_circle : Icons.play_circle, color: t.gold), onPressed: () => _play(r)),
                ),
            ]),
          ),
        ])),
        const SizedBox(height: 14),
        FilledButton.icon(
          icon: const Icon(Icons.notifications_active),
          label: Text(l.s('جرّب تنبيهاً الآن', 'Preview a reminder now')),
          onPressed: () async {
            await NotificationService.requestPermission();
            final (title, body) = await ReminderService.textFor(s, c, DateTime.now().minute);
            await NotificationService.previewReminder(title, body, c.sound);
          },
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.fingerprint),
          label: Text(l.s('عدّاد الصلاة على النبي والذكر', 'Salawat & dhikr counter')),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbihScreen(initial: 5))),
        ),
        const SizedBox(height: 8),
        Text(l.s('النصوص مأخوذة من حصن المسلم (صحيح البخاري ومسلم وغيرهما) ولا تُولَّد بالذكاء الاصطناعي.', 'Texts come from Hisn al-Muslim (Bukhari, Muslim and others), never AI-generated.'), style: TextStyle(color: t.text2, fontSize: 11)),
      ]),
    );
  }
}
