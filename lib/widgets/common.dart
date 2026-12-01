import 'package:flutter/material.dart';
import '../core/theme.dart';

MTheme mt(BuildContext c) {
  // Recover our token set from the Material scheme (id by primary colour).
  final p = Theme.of(c).colorScheme.primary;
  for (final t in MTheme.all) {
    if (t.gold == p) return t;
  }
  return MTheme.royal;
}

class MCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  const MCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color, this.gradient});
  @override
  Widget build(BuildContext context) {
    final t = mt(context);
    return Container(
      decoration: BoxDecoration(
          color: gradient == null && !(t.isRoyal && color == null) ? (color ?? t.card) : null,
          gradient: gradient ?? (t.isRoyal && color == null
              ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF182B47), Color(0xFF111E34)])
              : null),
          borderRadius: BorderRadius.circular(t.isRoyal ? 26 : 22), boxShadow: t.shadow,
          border: Border.all(color: t.gold.withValues(alpha: t.isRoyal ? 0.2 : 0.10))),
      child: Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: BorderRadius.circular(t.isRoyal ? 26 : 22), onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) {
    final t = mt(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(children: [
        Expanded(child: Text(text, style: TextStyle(color: t.gold, fontWeight: FontWeight.w800, fontSize: 15))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class GradientBackdrop extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  const GradientBackdrop({super.key, required this.child, this.colors});
  @override
  Widget build(BuildContext context) {
    final t = mt(context);
    return Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors ?? [t.bg2, t.bg])),
      child: child,
    );
  }
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

/// Geometric 8-point star used as the brand mark.
class StarPainter extends CustomPainter {
  final Color color;
  final double stroke;
  StarPainter(this.color, {this.stroke = 2});
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - stroke;
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = stroke..strokeJoin = StrokeJoin.round;
    for (var k = 0; k < 2; k++) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = (i * 90 + k * 45) * 3.141592653589793 / 180;
        final pt = Offset(c.dx + r * (i == 0 ? 1 : 1) * _cos(a), c.dy + r * _sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }
  }

  double _cos(double a) => _m(a, true);
  double _sin(double a) => _m(a, false);
  double _m(double a, bool cosine) {
    // small dependency-free trig via dart:math-free Taylor is unnecessary; use Offset.fromDirection
    final o = Offset.fromDirection(a, 1);
    return cosine ? o.dx : o.dy;
  }

  @override
  bool shouldRepaint(StarPainter o) => o.color != color;
}
