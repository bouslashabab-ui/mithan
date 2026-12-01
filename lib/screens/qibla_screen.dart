import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../prayer/prayer_engine.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});
  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  bool _buzzed = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = context.l;
    final t = mt(context);
    final bearing = PrayerEngine.qibla(s.lat, s.lng);
    final km = PrayerEngine.distanceToKaaba(s.lat, s.lng);
    String num(String x) => l.ar ? toArabicDigits(x) : x;
    return Scaffold(
      appBar: AppBar(title: Text(l.s('اتجاه القبلة', 'Qibla'))),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (c, snap) {
          final heading = snap.data?.heading;
          final noSensor = snap.hasData && heading == null;
          double rot = 0;
          bool aligned = false;
          if (heading != null) {
            rot = (bearing - heading) * math.pi / 180;
            var diff = ((bearing - heading) % 360 + 360) % 360;
            if (diff > 180) diff -= 360;
            aligned = diff.abs() < 3;
            if (aligned && !_buzzed && s.haptics) {
              HapticFeedback.mediumImpact();
              _buzzed = true;
            }
            if (!aligned) _buzzed = false;
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            Center(
              child: SizedBox(
                width: 280, height: 280,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, color: t.card,
                        border: Border.all(color: aligned ? t.success : t.gold.withValues(alpha: 0.4), width: aligned ? 4 : 2)),
                  ),
                  Transform.rotate(
                    angle: heading == null ? bearing * math.pi / 180 : rot,
                    child: CustomPaint(size: const Size(260, 260), painter: _NeedlePainter(t.gold, t.text2)),
                  ),
                  Icon(Icons.mosque, color: t.gold, size: 30),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Center(child: Text('${num(bearing.toStringAsFixed(1))}°', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: t.gold))),
            Center(child: Text(l.s('اتجاه القبلة من الشمال', 'Qibla bearing from true north'), style: TextStyle(color: t.text2))),
            const SizedBox(height: 14),
            if (aligned) Center(child: Text(l.s('أنت في اتجاه القبلة ✓', 'You are facing the Qibla ✓'), style: TextStyle(color: t.success, fontWeight: FontWeight.w800))),
            if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator()),
            if (noSensor || snap.hasError)
              MCard(child: Text(l.s('لا يوجد حساس بوصلة في هذا الجهاز. الاتجاه الظاهر ثابت بالنسبة للشمال الحقيقي.', 'No compass sensor on this device. The needle shows the fixed bearing from north.'))),
            const SizedBox(height: 12),
            MCard(child: Column(children: [
              Row(children: [Expanded(child: Text(l.s('المسافة إلى الكعبة', 'Distance to Kaaba'), style: TextStyle(color: t.text2))), Text('${num(km.round().toString())} ${l.s('كم', 'km')}', style: const TextStyle(fontWeight: FontWeight.w700))]),
              const SizedBox(height: 6),
              Row(children: [Expanded(child: Text(l.s('الموقع', 'Location'), style: TextStyle(color: t.text2))), Text(s.cityName, style: const TextStyle(fontWeight: FontWeight.w700))]),
            ])),
            const SizedBox(height: 10),
            Text(l.s('للدقة: ابعد الهاتف عن المعادن والمغناطيس وحرّكه على شكل ٨ لمعايرة البوصلة.', 'For accuracy: keep the phone away from metal/magnets and move it in a figure-8 to calibrate.'),
                style: TextStyle(color: t.text2, fontSize: 12)),
          ]);
        },
      ),
    );
  }
}

class _NeedlePainter extends CustomPainter {
  final Color gold, grey;
  _NeedlePainter(this.gold, this.grey);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final tip = Path()
      ..moveTo(c.dx, c.dy - r + 8)
      ..lineTo(c.dx - 14, c.dy)
      ..lineTo(c.dx + 14, c.dy)
      ..close();
    canvas.drawPath(tip, Paint()..color = gold);
    final tail = Path()
      ..moveTo(c.dx, c.dy + r - 40)
      ..lineTo(c.dx - 10, c.dy)
      ..lineTo(c.dx + 10, c.dy)
      ..close();
    canvas.drawPath(tail, Paint()..color = grey.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(_NeedlePainter o) => false;
}
