import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';
import 'package:mithan/core/settings.dart';
import 'package:mithan/screens/shell.dart';
import 'package:mithan/main_web_demo.dart';
import 'package:mithan/services/data_repo.dart';

class S extends SettingsNotifier {
  S(this.v);
  final AppSettings v;
  @override
  AppSettings build() => v;
  @override
  Future<void> update(AppSettings Function(AppSettings) f) async { state = f(state); }
}

class T extends TabNotifier {
  T(this.v);
  final int v;
  @override
  int build() => v;
}

Future<void> shot(WidgetTester tester, String name, {String screen = '', int tab = 0, bool light = false}) async {
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3.0;
  final s = light
      ? const AppSettings(theme: 'light', themeMode: 'light')
      : const AppSettings(theme: 'royal', themeMode: 'dark');
  AdhkarData? adhkar;
  await tester.runAsync(() async { adhkar = await loadAdhkar(); });
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsProvider.overrideWith(() => S(s)),
      tabProvider.overrideWith(() => T(tab)),
      adhkarProvider.overrideWith((ref) async => adhkar!),
    ],
    child: DemoApp(screen: screen),
  ));
  await tester.pump();
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  if (screen == 'memorial') {
    await tester.runAsync(() async {
      for (final n in ['memorial_1', 'memorial_2', 'memorial_3']) {
        await precacheImage(AssetImage('assets/img/$n.jpg'), tester.element(find.byType(MaterialApp)));
      }
    });
    await tester.pump();
  }
  if (screen == 'tasbih') {
    for (var i = 0; i < 12; i++) { await tester.tapAt(const Offset(400, 560)); await tester.pump(const Duration(milliseconds: 40)); }
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    prefsInstance = await SharedPreferences.getInstance();
    final fonts = {
      'Cairo': 'assets/fonts/Cairo.ttf',
      'Amiri': 'assets/fonts/Amiri-Regular.ttf',
      'AmiriQuran': 'assets/fonts/AmiriQuran-Regular.ttf',
      'ReemKufi': 'assets/fonts/ReemKufi.ttf',
    };
    final sdkIcons = File("${Platform.environment['HOME']}/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (sdkIcons.existsSync()) {
      final bytes = sdkIcons.readAsBytesSync();
      final fl = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)));
      await fl.load();
    }
    for (final e in fonts.entries) {
      final fl = FontLoader(e.key)..addFont(rootBundle.load(e.value));
      await fl.load();
    }
  });

  testWidgets('more dark', (t) => shot(t, 'more_dark', screen: 'more'));
  testWidgets('update dark', (t) => shot(t, 'update_dark', screen: 'update'));
  testWidgets('reminders dark', (t) => shot(t, 'reminders_dark', screen: 'reminders'));
  testWidgets('adhan dark', (t) => shot(t, 'adhan_dark', screen: 'adhan'));
  testWidgets('adhan fajr', (t) => shot(t, 'adhan_fajr', screen: 'adhan_fajr'));
  testWidgets('adhan dhuhr', (t) => shot(t, 'adhan_dhuhr', screen: 'adhan_dhuhr'));
  testWidgets('iqama dark', (t) => shot(t, 'iqama_dark', screen: 'iqama'));
  testWidgets('prayernotif dark', (t) => shot(t, 'prayernotif_dark', screen: 'prayernotif'));
  testWidgets('home dark', (t) => shot(t, 'home_dark'));
  testWidgets('home light', (t) => shot(t, 'home_light', light: true));
  testWidgets('prayer dark', (t) => shot(t, 'prayer_dark', tab: 1));
  testWidgets('prayer light', (t) => shot(t, 'prayer_light', tab: 1, light: true));
  testWidgets('quran dark', (t) => shot(t, 'quran_dark', tab: 2));
  testWidgets('quran light', (t) => shot(t, 'quran_light', tab: 2, light: true));
  testWidgets('adhkar dark', (t) => shot(t, 'adhkar_dark', screen: 'adhkarhome'));
  testWidgets('memorial dark', (t) => shot(t, 'memorial_dark', screen: 'memorial'));
  testWidgets('memorial light', (t) => shot(t, 'memorial_light', screen: 'memorial', light: true));
  testWidgets('adhkar light', (t) => shot(t, 'adhkar_light', screen: 'adhkarhome', light: true));
  testWidgets('qibla dark', (t) => shot(t, 'qibla_dark', screen: 'qibla'));
  testWidgets('qibla light', (t) => shot(t, 'qibla_light', screen: 'qibla', light: true));
  testWidgets('tasbih dark', (t) => shot(t, 'tasbih_dark', screen: 'tasbih'));
  testWidgets('tasbih light', (t) => shot(t, 'tasbih_light', screen: 'tasbih', light: true));
  testWidgets('settings dark', (t) => shot(t, 'settings_dark', screen: 'settings'));
  testWidgets('settings light', (t) => shot(t, 'settings_light', screen: 'settings', light: true));
}
