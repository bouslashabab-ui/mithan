import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Faint 8-point-star lattice used behind every screen of the royal design.
class StarPattern extends CustomPainter {
  final Color color;
  final double cell;
  StarPattern(this.color, {this.cell = 72});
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
  bool shouldRepaint(StarPattern o) => o.color != color;
}

/// Gold progress ring with a sweep gradient.
class GoldRing extends CustomPainter {
  final double value, stroke;
  final List<Color> colors;
  final Color track;
  GoldRing(this.value, this.colors, this.track, {this.stroke = 10});
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()..color = track..style = PaintingStyle.stroke..strokeWidth = stroke);
    canvas.drawArc(
        r, -math.pi / 2, math.pi * 2 * value.clamp(0.0, 1.0), false,
        Paint()
          ..shader = SweepGradient(startAngle: -math.pi / 2, endAngle: 3 * math.pi / 2, colors: colors).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(GoldRing o) => o.value != value;
}

/// Navy gradient + star lattice. Each route paints its own, so no gaps in transitions.
class RoyalBackdrop extends StatelessWidget {
  final Widget child;
  const RoyalBackdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF12213A), Color(0xFF0A1220)]))),
      Positioned.fill(child: CustomPaint(painter: StarPattern(const Color(0xFFE0BD72).withValues(alpha: .05)))),
      child,
    ]);
  }
}

class RoyalTransitions extends PageTransitionsBuilder {
  const RoyalTransitions();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .025), end: Offset.zero).animate(curved),
        child: RoyalBackdrop(child: child),
      ),
    );
  }
}
