import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('digit probe', (t) async {
    for (final e in {'Cairo': 'assets/fonts/Cairo.ttf', 'Amiri': 'assets/fonts/Amiri-Regular.ttf'}.entries) {
      final fl = FontLoader(e.key)..addFont(rootBundle.load(e.value));
      await fl.load();
    }
    await t.pumpWidget(Directionality(textDirection: TextDirection.rtl, child: Column(children: const [
      Text('٠', style: TextStyle(fontFamily: 'Cairo', fontSize: 64, fontWeight: FontWeight.w800, color: Colors.black)),
      Text('١٢', style: TextStyle(fontFamily: 'Cairo', fontSize: 64, fontWeight: FontWeight.w800, color: Colors.black)),
      Text('٠', style: TextStyle(fontFamily: 'Cairo', fontSize: 64, fontWeight: FontWeight.w300, color: Colors.black)),
      Text('0', style: TextStyle(fontFamily: 'Cairo', fontSize: 64, fontWeight: FontWeight.w800, color: Colors.black)),
    ])));
    await t.pump();
    await expectLater(find.byType(Column), matchesGoldenFile('goldens/fontprobe.png'));
  });
}
