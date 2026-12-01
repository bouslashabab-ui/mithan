import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Memorial screen shown after the splash: sadaqa jariya dedication with
/// the three photos, and a du'a for them. Personal build for Ahmed.
class MemorialScreen extends StatelessWidget {
  final VoidCallback onDone;
  const MemorialScreen({super.key, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = mt(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('صدقة جارية',
                  style: TextStyle(fontFamily: 'ReemKufi', fontSize: 34, color: t.gold, fontWeight: FontWeight.w700)),
              const SizedBox(height: 28),
              const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _MemorialPhoto('assets/img/memorial_1.jpg'),
                SizedBox(width: 14),
                _MemorialPhoto('assets/img/memorial_2.jpg'),
                SizedBox(width: 14),
                _MemorialPhoto('assets/img/memorial_3.jpg'),
              ]),
              const SizedBox(height: 28),
              Text(
                'صدقة جارية على روح مشحوت رجب الجبالي\nوروح محمد علي هاشم\nوروح أحمد ناصر عبد التواب',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Amiri', fontSize: 21, height: 1.9, color: t.text),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: t.gold.withValues(alpha: 0.25)),
                ),
                child: Text(
                  'اللهم اغفر لهم وارحمهم، وعافهم واعفُ عنهم، وأكرم نُزُلهم ووسّع مُدخلهم، واجعل قبورهم روضة من رياض الجنة، وتقبّل هذه الصدقة عنهم، واجمعنا بهم في مستقر رحمتك يا أرحم الراحمين.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 2.0, color: t.text),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onDone,
                  style: FilledButton.styleFrom(
                      backgroundColor: t.gold,
                      foregroundColor: t.bg,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                  child: Text(l.s('آمين', 'Ameen'),
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MemorialPhoto extends StatelessWidget {
  final String asset;
  const _MemorialPhoto(this.asset);
  @override
  Widget build(BuildContext context) {
    final t = mt(context);
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: t.gold, width: 2.5),
      ),
      child: ClipOval(
        child: Image.asset(asset, fit: BoxFit.cover, width: 96, height: 96,
            errorBuilder: (c, e, s) => Icon(Icons.person, size: 48, color: t.text2)),
      ),
    );
  }
}
