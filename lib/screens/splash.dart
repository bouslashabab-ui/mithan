import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../widgets/common.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = mt(context);
    final l = context.l;
    return Scaffold(
      body: GradientBackdrop(
        colors: [t.bg2, t.bg],
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (c, _) {
              final v = Curves.easeOutCubic.transform(_c.value);
              return Opacity(
                opacity: v,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Transform.rotate(
                    angle: (1 - v) * 1.2,
                    child: SizedBox(width: 120, height: 120, child: CustomPaint(painter: StarPainter(t.gold, stroke: 3))),
                  ),
                  const SizedBox(height: 28),
                  Text('مِئذان', style: TextStyle(fontFamily: 'ReemKufi', fontSize: 46, color: t.gold)),
                  const SizedBox(height: 4),
                  Text('MITHAN', style: TextStyle(letterSpacing: 8, fontSize: 14, color: t.text2, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  Text(l.s('الصلاة · القرآن · الأذكار', 'Prayer · Quran · Adhkar'), style: TextStyle(color: t.text2, fontSize: 13)),
                ]),
              );
            },
          ),
        ),
      ),
    );
  }
}
