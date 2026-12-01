import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mithan/design/mockups.dart';

Future<void> shot(WidgetTester t, String name, Widget w) async {
  t.view.physicalSize = const Size(1125, 2436);
  t.view.devicePixelRatio = 3.0;
  await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Cairo'), home: w));
  await t.pump();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/design/$name.png'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final sdkIcons = File("${Platform.environment['HOME']}/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (sdkIcons.existsSync()) {
      final fl = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(sdkIcons.readAsBytesSync())));
      await fl.load();
    }
    for (final e in {'Cairo': 'assets/fonts/Cairo.ttf', 'Amiri': 'assets/fonts/Amiri-Regular.ttf', 'ReemKufi': 'assets/fonts/ReemKufi.ttf'}.entries) {
      final fl = FontLoader(e.key)..addFont(rootBundle.load(e.value));
      await fl.load();
    }
  });
  testWidgets('A home', (t) => shot(t, 'A_home', const DesignA()));
  testWidgets('A times', (t) => shot(t, 'A_times', const DesignA(page: 1)));
  testWidgets('B home', (t) => shot(t, 'B_home', const DesignB()));
  testWidgets('B adhkar', (t) => shot(t, 'B_adhkar', const DesignB(page: 1)));
  testWidgets('C home', (t) => shot(t, 'C_home', const DesignC()));
  testWidgets('C tasbih', (t) => shot(t, 'C_tasbih', const DesignC(page: 1)));
}
