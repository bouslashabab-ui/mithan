// Demo entrypoint for rendered screenshots (flutter build web).
// Driven by URL query params: ?theme=midnight|light&tab=0..4&screen=qibla|tasbih|...
import 'package:flutter/material.dart';
import 'screens/more_screen.dart';
import 'widgets/update_dialog.dart';
import 'services/update_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/l10n.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'screens/shell.dart';
import 'screens/qibla_screen.dart';
import 'screens/tasbih_screen.dart';
import 'screens/tracker_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/ramadan_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/prayer_screen.dart';
import 'screens/iqama_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/adhkar_screen.dart';
import 'screens/memorial_screen.dart';

class _DemoSettings extends SettingsNotifier {
  _DemoSettings(this.s);
  final AppSettings s;
  @override
  AppSettings build() => s;
  @override
  Future<void> update(AppSettings Function(AppSettings) f) async { state = f(state); }
}

class _DemoTab extends TabNotifier {
  _DemoTab(this.v);
  final int v;
  @override
  int build() => v;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  prefsInstance = await SharedPreferences.getInstance();
  final q = Uri.base.queryParameters;
  final theme = q['theme'] ?? 'royal';
  final tab = int.tryParse(q['tab'] ?? '0') ?? 0;
  final screen = q['screen'] ?? '';
  final s = AppSettings(
    theme: theme,
    themeMode: theme == 'light' ? 'light' : 'dark',
    lang: q['lang'] ?? 'ar',
  );
  runApp(ProviderScope(
    overrides: [
      settingsProvider.overrideWith(() => _DemoSettings(s)),
      tabProvider.overrideWith(() => _DemoTab(tab)),
    ],
    child: DemoApp(screen: screen),
  ));
}

class DemoApp extends ConsumerWidget {
  const DemoApp({super.key, required this.screen});
  final String screen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final l = L(s.lang);
    var tid = s.theme;
    if (s.themeMode == 'light') tid = 'light';
    if (s.themeMode == 'dark' && tid == 'light') tid = 'royal';
    final t = MTheme.byId(tid);
    final pages = <String, Widget>{
      'qibla': const QiblaScreen(),
      'tasbih': const TasbihScreen(),
      'settings': const SettingsScreen(),
      'tracker': const TrackerScreen(),
      'calendar': const CalendarScreen(),
      'ramadan': const RamadanScreen(),
      'reminders': const RemindersScreen(),
      'adhan': const AdhanLibraryScreen(),
      'adhan_fajr': const AdhanLibraryScreen(pick: 'alafasy', prayer: 0),
      'adhan_dhuhr': const AdhanLibraryScreen(pick: 'alafasy_reg', prayer: 1),
      'iqama': const IqamaDuaScreen(),
      'prayernotif': const PrayerNotifScreen(initial: 1),
      'reader': const ReaderScreen(surah: 1),
      'adhkarhome': const AdhkarHome(),
      'memorial': MemorialScreen(onDone: () {}),
      'more': const MoreScreen(),
      'update': const _UpdateDemo(),
    };
    return LScope(
      l: l,
      child: MaterialApp(
        title: 'صدقة',
        debugShowCheckedModeBanner: false,
        theme: t.data(l.rtl),
        locale: Locale(s.lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, child) => Directionality(
          textDirection: l.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        home: pages[screen] ?? const Shell(),
      ),
    );
  }
}

class _UpdateDemo extends StatefulWidget {
  const _UpdateDemo();
  @override
  State<_UpdateDemo> createState() => _UpdateDemoState();
}

class _UpdateDemoState extends State<_UpdateDemo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => showUpdateDialog(
        context,
        const UpdateInfo(7, '1.2.0', 'https://example.com/a.apk', 1000, '', 'واجهة ذهب ملكي الجديدة\nأذان بأصوات المؤذنين\nتحسينات في الأداء')));
  }

  @override
  Widget build(BuildContext context) => const Shell();
}
