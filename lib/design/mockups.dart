// Design-direction mockups (static data) used to let the user pick a look
// before the real app is restyled. Not part of the shipped app UI.
import 'dart:math' as math;
import 'package:flutter/material.dart';

String ar(String s) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

const prayers = [
  ('الفجر', '4:52', 'ص'),
  ('الشروق', '6:18', 'ص'),
  ('الظهر', '11:56', 'ص'),
  ('العصر', '2:36', 'م'),
  ('المغرب', '5:17', 'م'),
  ('العشاء', '6:41', 'م'),
];
const nextIdx = 2;

class Pattern extends CustomPainter {
  final Color color;
  final double cell;
  Pattern(this.color, {this.cell = 72});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        final c = Offset(x, y);
        final r = cell * 0.34;
        for (var k = 0; k < 2; k++) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final o = Offset.fromDirection((i * 90 + k * 45) * math.pi / 180, r);
            i == 0 ? path.moveTo(c.dx + o.dx, c.dy + o.dy) : path.lineTo(c.dx + o.dx, c.dy + o.dy);
          }
          path.close();
          canvas.drawPath(path, p);
        }
        canvas.drawCircle(c + Offset(cell / 2, cell / 2), 2, p);
      }
    }
  }

  @override
  bool shouldRepaint(Pattern o) => false;
}

class Ring extends CustomPainter {
  final double value, stroke;
  final List<Color> colors;
  final Color track;
  Ring(this.value, this.colors, this.track, {this.stroke = 10});
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()..color = track..style = PaintingStyle.stroke..strokeWidth = stroke);
    canvas.drawArc(
        r, -math.pi / 2, math.pi * 2 * value, false,
        Paint()
          ..shader = SweepGradient(startAngle: -math.pi / 2, endAngle: 3 * math.pi / 2, colors: colors).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(Ring o) => false;
}

Widget _frame(Widget child, {Color text = Colors.white, bool dark = true}) {
  final base = ThemeData(brightness: dark ? Brightness.dark : Brightness.light, fontFamily: 'Cairo');
  return Directionality(
      textDirection: TextDirection.rtl,
      child: Theme(data: base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Cairo', bodyColor: text, displayColor: text)), child: child));
}

class _Nav extends StatelessWidget {
  final Color bg, on, off;
  final bool pill;
  final int sel;
  const _Nav(this.bg, this.on, this.off, {this.pill = false, this.sel = 0});
  @override
  Widget build(BuildContext context) {
    const items = [(Icons.home_rounded, 'الرئيسية'), (Icons.access_time_rounded, 'المواقيت'), (Icons.menu_book_rounded, 'القرآن'), (Icons.auto_awesome, 'الأذكار'), (Icons.grid_view_rounded, 'المزيد')];
    return Container(
      margin: pill ? const EdgeInsets.fromLTRB(18, 0, 18, 16) : EdgeInsets.zero,
      padding: EdgeInsets.fromLTRB(8, 10, 8, pill ? 10 : 22),
      decoration: BoxDecoration(color: bg, borderRadius: pill ? BorderRadius.circular(30) : null, boxShadow: pill ? [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 24, offset: const Offset(0, 8))] : null),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        for (var i = 0; i < items.length; i++)
          Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(color: i == sel ? on.withValues(alpha: .16) : null, borderRadius: BorderRadius.circular(20)),
              child: Icon(items[i].$1, color: i == sel ? on : off, size: 24),
            ),
            const SizedBox(height: 2),
            Text(items[i].$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: i == sel ? on : off)),
          ]),
      ]),
    );
  }
}

// ---------------------------------------------------------------- A: Royal night gold
class DesignA extends StatelessWidget {
  final int page; // 0 home, 1 prayer times
  const DesignA({super.key, this.page = 0});
  static const bg = Color(0xFF0A1220), card = Color(0xFF14233B), gold = Color(0xFFE0BD72), gold2 = Color(0xFF9E7B38);

  @override
  Widget build(BuildContext context) {
    return _frame(Scaffold(
      backgroundColor: bg,
      body: Stack(children: [
        Positioned.fill(child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF12213A), bg])))),
        Positioned.fill(child: CustomPaint(painter: Pattern(gold.withValues(alpha: .05)))),
        SafeArea(child: Column(children: [
          Expanded(child: page == 0 ? _home() : _times()),
          const _Nav(Color(0xFF0F1B2F), gold, Color(0xFF7F8BA0)),
        ])),
      ]),
    ));
  }

  Widget _head(String title, String sub) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold.withValues(alpha: .6)), gradient: LinearGradient(colors: [gold.withValues(alpha: .25), Colors.transparent])),
            child: const Icon(Icons.nightlight_round, color: gold, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, color: gold, fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(fontSize: 12.5, color: Color(0xFF9AA7BC))),
          ])),
          const Icon(Icons.notifications_none_rounded, color: Color(0xFFC9D1DE)),
        ]),
      );

  Widget _home() {
    return ListView(padding: const EdgeInsets.only(bottom: 14), children: [
      _head('السلام عليكم', ar('١٢ جمادى الآخرة ١٤٤٨') + '  ·  القاهرة'),
      const SizedBox(height: 18),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B2F50), Color(0xFF101C31)]),
          border: Border.all(color: gold.withValues(alpha: .35)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .4), blurRadius: 28, offset: const Offset(0, 14))],
        ),
        child: Column(children: [
          SizedBox(
            width: 214, height: 214,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: const Size(214, 214), painter: Ring(.62, const [gold2, gold, Color(0xFFFFE9B0), gold2], Colors.white12, stroke: 9)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('الصلاة القادمة', style: TextStyle(fontSize: 12.5, color: Color(0xFF9AA7BC))),
                const Text('الظهر', style: TextStyle(fontFamily: 'Amiri', fontSize: 46, color: gold, fontWeight: FontWeight.w700, height: 1.15)),
                Text(ar('3:47:12'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w300, letterSpacing: 2, fontFeatures: [FontFeature.tabularFigures()])),
                const Text('متبقي', style: TextStyle(fontSize: 11.5, color: Color(0xFF9AA7BC))),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 0; i < prayers.length; i++)
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: i == nextIdx ? gold : Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  Text(prayers[i].$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == nextIdx ? const Color(0xFF0A1220) : const Color(0xFFB8C2D3))),
                  const SizedBox(height: 3),
                  Text(ar(prayers[i].$2), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: i == nextIdx ? const Color(0xFF0A1220) : Colors.white)),
                ]),
              ),
          ]),
        ]),
      ),
      const SizedBox(height: 18),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final a in const [(Icons.explore_outlined, 'القبلة'), (Icons.fingerprint, 'التسبيح'), (Icons.wb_sunny_outlined, 'أذكار الصباح'), (Icons.menu_book_outlined, 'المصحف')])
            Column(children: [
              Container(
                width: 70, height: 70,
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(24), border: Border.all(color: gold.withValues(alpha: .18))),
                child: Icon(a.$1, color: gold, size: 28),
              ),
              const SizedBox(height: 6),
              Text(a.$2, style: const TextStyle(fontSize: 11.5, color: Color(0xFFC9D1DE))),
            ]),
        ]),
      ),
      const SizedBox(height: 16),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(26), border: Border.all(color: gold.withValues(alpha: .15))),
        child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: gold.withValues(alpha: .14), shape: BoxShape.circle), child: const Icon(Icons.menu_book_rounded, color: gold)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('وِردك اليوم من القرآن', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: const LinearProgressIndicator(value: .4, minHeight: 6, color: gold, backgroundColor: Colors.white12)),
            const SizedBox(height: 4),
            Text('${ar('٢')} من ${ar('٥')} صفحات', style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA7BC))),
          ])),
          const SizedBox(width: 10),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(gradient: const LinearGradient(colors: [gold, gold2]), borderRadius: BorderRadius.circular(16)), child: const Text('أكمل', style: TextStyle(color: Color(0xFF0A1220), fontWeight: FontWeight.w800))),
        ]),
      ),
    ]);
  }

  Widget _times() {
    return ListView(padding: const EdgeInsets.only(bottom: 14), children: [
      _head('مواقيت الصلاة', 'القاهرة · ${ar('الثلاثاء ١ ديسمبر')}'),
      const SizedBox(height: 16),
      for (var i = 0; i < prayers.length; i++)
        Container(
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: i == nextIdx ? null : card,
            gradient: i == nextIdx ? const LinearGradient(colors: [Color(0xFF3A3220), Color(0xFF1C2A44)]) : null,
            border: Border.all(color: i == nextIdx ? gold.withValues(alpha: .7) : gold.withValues(alpha: .12)),
          ),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withValues(alpha: i == nextIdx ? .25 : .1)), child: Icon(i == 1 ? Icons.wb_twilight : Icons.mosque_outlined, color: gold, size: 22)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(prayers[i].$1, style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.w700, color: i == nextIdx ? gold : Colors.white)),
              if (i == nextIdx) const Text('القادمة · بعد ٣:٤٧', style: TextStyle(fontSize: 11, color: Color(0xFFB8C2D3))),
            ])),
            Text('${ar(prayers[i].$2)} ${prayers[i].$3}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: i == nextIdx ? gold : Colors.white)),
            const SizedBox(width: 12),
            Icon(i == 1 ? Icons.notifications_off_outlined : Icons.volume_up_rounded, color: i == 1 ? const Color(0xFF6B778C) : gold, size: 22),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- B: Emerald & cream (light)
class DesignB extends StatelessWidget {
  final int page; // 0 home, 1 adhkar counter
  const DesignB({super.key, this.page = 0});
  static const cream = Color(0xFFF6F0E1), emerald = Color(0xFF0E5A45), emerald2 = Color(0xFF0A3F31), gold = Color(0xFFC9A24C), ink = Color(0xFF16231F);

  @override
  Widget build(BuildContext context) {
    return _frame(Scaffold(
      backgroundColor: cream,
      body: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: Pattern(emerald.withValues(alpha: .06)))),
        Column(children: [
          Expanded(child: page == 0 ? _home() : _counter()),
          const _Nav(Colors.white, emerald, Color(0xFF8A958F)),
        ]),
      ]),
    ), text: ink, dark: false);
  }

  Widget _home() {
    return ListView(padding: EdgeInsets.zero, children: [
      ClipPath(
        clipper: _Arch(),
        child: Container(
          height: 372,
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [emerald, emerald2])),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: Pattern(Colors.white.withValues(alpha: .05)))),
            Positioned(bottom: 40, left: 0, right: 0, child: SizedBox(height: 96, child: CustomPaint(painter: _Skyline()))),
            SafeArea(
              bottom: false,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                  child: Row(children: [
                    const Icon(Icons.notifications_none_rounded, color: Colors.white),
                    const Spacer(),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      const Text('صدقة', style: TextStyle(fontFamily: 'ReemKufi', fontSize: 26, color: Colors.white)),
                      Text(ar('١٢ جمادى الآخرة ١٤٤٨'), style: const TextStyle(fontSize: 12, color: Color(0xFFBFD8CE))),
                    ]),
                  ]),
                ),
                const SizedBox(height: 18),
                const Text('الصلاة القادمة', style: TextStyle(fontSize: 13, color: Color(0xFFBFD8CE))),
                const Text('الظهر', style: TextStyle(fontFamily: 'Amiri', fontSize: 62, color: Colors.white, fontWeight: FontWeight.w700, height: 1.1)),
                Text('${ar('11:56')} ص', style: const TextStyle(fontSize: 22, color: Color(0xFFF1D78F), fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white24)),
                  child: Text('بعد ${ar('3:47:12')}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: 1)),
                ),
              ]),
            ),
          ]),
        ),
      ),
      Transform.translate(
        offset: const Offset(0, -26),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 18),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: emerald.withValues(alpha: .12), blurRadius: 24, offset: const Offset(0, 10))]),
          child: Column(children: [
            for (var i = 0; i < prayers.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(color: i == nextIdx ? emerald.withValues(alpha: .09) : null, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: i < nextIdx ? emerald : (i == nextIdx ? gold : const Color(0xFFD5D9D2)), border: i == nextIdx ? Border.all(color: emerald, width: 2) : null)),
                  const SizedBox(width: 14),
                  Expanded(child: Text(prayers[i].$1, style: TextStyle(fontSize: 16, fontWeight: i == nextIdx ? FontWeight.w800 : FontWeight.w600, color: i == nextIdx ? emerald : ink))),
                  Text('${ar(prayers[i].$2)} ${prayers[i].$3}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: i == nextIdx ? emerald : ink)),
                ]),
              ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(children: [
          for (final a in const [(Icons.explore_outlined, 'القبلة'), (Icons.fingerprint, 'التسبيح'), (Icons.wb_sunny_outlined, 'أذكار الصباح')]) ...[
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: emerald.withValues(alpha: .1))),
                child: Column(children: [Icon(a.$1, color: emerald, size: 26), const SizedBox(height: 4), Text(a.$2, style: const TextStyle(fontSize: 11.5, color: ink, fontWeight: FontWeight.w600))]),
              ),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 12),
    ]);
  }

  Widget _counter() {
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: Row(children: [
            const Icon(Icons.arrow_forward_rounded, color: ink),
            const Expanded(child: Center(child: Text('أذكار الصباح', style: TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.w700, color: emerald)))),
            const Icon(Icons.bookmark_border_rounded, color: ink),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 14, 26, 0),
          child: Row(children: [
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: const LinearProgressIndicator(value: .3, minHeight: 6, color: emerald, backgroundColor: Color(0xFFE0DDD0)))),
            const SizedBox(width: 10),
            Text('${ar('٣')} / ${ar('١٠')}', style: const TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 13)),
          ]),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(18, 18, 18, 0),
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: emerald.withValues(alpha: .12), blurRadius: 24, offset: const Offset(0, 10))], border: Border.all(color: gold.withValues(alpha: .5))),
          child: Column(children: [
            const Text('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 34, height: 1.8, color: ink, fontWeight: FontWeight.w700)),
            Container(margin: const EdgeInsets.symmetric(vertical: 14), height: 1, color: gold.withValues(alpha: .5)),
            const Text('التكرار: ٣٣ مرة', style: TextStyle(color: Color(0xFF5E6B65), fontSize: 13)),
            const SizedBox(height: 22),
            SizedBox(
              width: 176, height: 176,
              child: Stack(alignment: Alignment.center, children: [
                CustomPaint(size: const Size(176, 176), painter: Ring(.55, const [emerald, Color(0xFF2FA37A), emerald], const Color(0xFFE6E2D2), stroke: 10)),
                Container(width: 138, height: 138, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF14785C), emerald2])), alignment: Alignment.center, child: Text(ar('18'), style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w300, color: Colors.white))),
              ]),
            ),
            const SizedBox(height: 10),
            const Text('اضغط للعدّ', style: TextStyle(color: Color(0xFF5E6B65), fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final a in const [(Icons.refresh_rounded, 'إعادة'), (Icons.skip_next_rounded, 'التالي'), (Icons.share_outlined, 'مشاركة')])
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: emerald.withValues(alpha: .15))),
              child: Row(children: [Icon(a.$1, size: 18, color: emerald), const SizedBox(width: 6), Text(a.$2, style: const TextStyle(fontSize: 12.5, color: ink, fontWeight: FontWeight.w600))]),
            ),
        ]),
      ]),
    );
  }
}

class _Arch extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final p = Path()..moveTo(0, 0)..lineTo(s.width, 0)..lineTo(s.width, s.height - 40);
    p.quadraticBezierTo(s.width / 2, s.height + 30, 0, s.height - 40);
    return p..close();
  }

  @override
  bool shouldReclip(_) => false;
}

class _Skyline extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.black.withValues(alpha: .18);
    final w = s.width, h = s.height;
    final path = Path()..moveTo(0, h);
    // left small domes
    path.lineTo(0, h * .7);
    path.lineTo(w * .12, h * .7);
    path.arcToPoint(Offset(w * .28, h * .7), radius: Radius.circular(w * .08));
    path.lineTo(w * .34, h * .7);
    // minaret
    path.lineTo(w * .34, h * .25);
    path.lineTo(w * .355, h * .12);
    path.lineTo(w * .37, h * .25);
    path.lineTo(w * .37, h * .7);
    // main dome
    path.lineTo(w * .40, h * .7);
    path.arcToPoint(Offset(w * .64, h * .7), radius: Radius.circular(w * .15));
    path.lineTo(w * .67, h * .7);
    // right minaret
    path.lineTo(w * .67, h * .25);
    path.lineTo(w * .685, h * .12);
    path.lineTo(w * .70, h * .25);
    path.lineTo(w * .70, h * .7);
    path.lineTo(w * .78, h * .7);
    path.arcToPoint(Offset(w * .94, h * .7), radius: Radius.circular(w * .08));
    path.lineTo(w, h * .7);
    path.lineTo(w, h);
    path.close();
    c.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ---------------------------------------------------------------- C: Minimal graphite
class DesignC extends StatelessWidget {
  final int page; // 0 home, 1 tasbih
  const DesignC({super.key, this.page = 0});
  static const bg = Color(0xFF111214), line = Color(0xFF26282C), mute = Color(0xFF8B8F97), accent = Color(0xFFE08A5B);

  @override
  Widget build(BuildContext context) {
    return _frame(Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: Column(children: [
        Expanded(child: page == 0 ? _home() : _tasbih()),
        const _Nav(Color(0xFF1A1C20), accent, mute, pill: true),
      ])),
    ));
  }

  Widget _home() {
    return ListView(padding: const EdgeInsets.fromLTRB(26, 18, 26, 10), children: [
      Row(children: [
        Text(ar('الثلاثاء، ١ ديسمبر'), style: const TextStyle(color: mute, fontSize: 13)),
        const Spacer(),
        const Text('القاهرة', style: TextStyle(color: mute, fontSize: 13)),
        const SizedBox(width: 4),
        const Icon(Icons.place_outlined, color: mute, size: 16),
      ]),
      const SizedBox(height: 30),
      const Text('الصلاة القادمة · الظهر', style: TextStyle(color: accent, fontSize: 14, fontWeight: FontWeight.w700)),
      Text(ar('11:56'), style: const TextStyle(fontSize: 92, fontWeight: FontWeight.w200, height: 1.05, letterSpacing: -2)),
      Text('بعد ${ar('3 ساعات و47 دقيقة')}', style: const TextStyle(color: mute, fontSize: 15)),
      const SizedBox(height: 26),
      SizedBox(height: 120, child: CustomPaint(painter: _SunArc(), size: Size.infinite)),
      const SizedBox(height: 14),
      for (var i = 0; i < prayers.length; i++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i == prayers.length - 1 ? Colors.transparent : line))),
          child: Row(children: [
            Container(width: 3, height: 22, margin: const EdgeInsets.only(left: 14), color: i == nextIdx ? accent : Colors.transparent),
            Expanded(child: Text(prayers[i].$1, style: TextStyle(fontSize: 17, fontWeight: i == nextIdx ? FontWeight.w700 : FontWeight.w400, color: i < nextIdx ? mute : Colors.white))),
            Text('${ar(prayers[i].$2)} ${prayers[i].$3}', style: TextStyle(fontSize: 17, fontWeight: i == nextIdx ? FontWeight.w700 : FontWeight.w300, color: i == nextIdx ? accent : (i < nextIdx ? mute : Colors.white))),
          ]),
        ),
    ]);
  }

  Widget _tasbih() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
        child: Row(children: [
          const Icon(Icons.arrow_forward_rounded),
          const Spacer(),
          const Text('التسبيح', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const Spacer(),
          const Icon(Icons.more_horiz_rounded),
        ]),
      ),
      const SizedBox(height: 36),
      const Text('سُبْحَانَ اللَّهِ', style: TextStyle(fontFamily: 'Amiri', fontSize: 44, color: accent, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('الهدف ${ar('33')}', style: const TextStyle(color: mute, fontSize: 14)),
      const Spacer(),
      SizedBox(
        width: 270, height: 270,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: const Size(270, 270), painter: Ring(.55, const [accent, Color(0xFFF2B48C), accent], line, stroke: 6)),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ar('18'), style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w200, height: 1)),
            Text('من ${ar('33')}', style: const TextStyle(color: mute, fontSize: 14)),
          ]),
        ]),
      ),
      const Spacer(),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final a in const [(Icons.refresh_rounded, 'إعادة'), (Icons.vibration_rounded, 'اهتزاز'), (Icons.history_rounded, 'السجل')])
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 84, padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border.all(color: line), borderRadius: BorderRadius.circular(18)),
            child: Column(children: [Icon(a.$1, size: 22, color: Colors.white), const SizedBox(height: 4), Text(a.$2, style: const TextStyle(fontSize: 11.5, color: mute))]),
          ),
      ]),
      const SizedBox(height: 18),
    ]);
  }
}

class _SunArc extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    const accent = DesignC.accent;
    final r = Rect.fromLTWH(0, 20, s.width, s.height * 1.7);
    c.drawArc(r, math.pi, math.pi, false, Paint()..color = DesignC.line..style = PaintingStyle.stroke..strokeWidth = 2);
    // progress part (sun has travelled 52% of the day arc)
    const prog = .52;
    c.drawArc(r, math.pi, math.pi * prog, false, Paint()..color = accent..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round);
    final center = r.center;
    Offset at(double f) => center + Offset(-math.cos(math.pi * f) * r.width / 2, -math.sin(math.pi * f) * r.height / 2);
    for (final f in const [.0, .12, .5, .76, .9, 1.0]) {
      c.drawCircle(at(f), 3.5, Paint()..color = f <= prog ? accent : DesignC.mute);
    }
    c.drawCircle(at(prog), 9, Paint()..color = accent.withValues(alpha: .25));
    c.drawCircle(at(prog), 5.5, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_) => false;
}
