import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/l10n.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'screens/memorial_screen.dart';
import 'screens/shell.dart';
import 'screens/splash.dart';
import 'services/notification_service.dart';
import 'services/widget_service.dart';
import 'services/reminder_service.dart';
import 'services/ui_sfx.dart';
import 'services/update_service.dart';
import 'widgets/update_dialog.dart';

final navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefsInstance = await SharedPreferences.getInstance();
  try {
    await NotificationService.init();
  } catch (_) {}
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  runApp(const ProviderScope(child: MithanApp()));
  Future.delayed(const Duration(seconds: 2), UISfx.init);
}

class MithanApp extends ConsumerStatefulWidget {
  const MithanApp({super.key});
  @override
  ConsumerState<MithanApp> createState() => _MithanAppState();
}

class _MithanAppState extends ConsumerState<MithanApp> with WidgetsBindingObserver {
  bool _splash = true;
  bool _memorial = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.afterReschedule = () => ReminderService.schedule(ref.read(settingsProvider), ref.read(reminderProvider));
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _scheduleUpdateCheck();
  }

  bool _updateShown = false;
  void _scheduleUpdateCheck() {
    if (!UpdateService.supported) return;
    Future.delayed(const Duration(seconds: 8), () async {
      try {
        final info = await UpdateService.check();
        if (info == null) return;
        for (var i = 0; i < 20 && mounted; i++) {
          if (!_splash && !_memorial && navKey.currentContext != null) {
            if (!_updateShown) {
              _updateShown = true;
              await showUpdateDialog(navKey.currentContext!, info);
            }
            return;
          }
          await Future.delayed(const Duration(seconds: 3));
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = ref.read(settingsProvider);
    try {
      await NotificationService.reschedule(s);
      if (s.persistent) {
        await NotificationService.showPersistent(s);
      } else {
        await NotificationService.hidePersistent();
      }
    } catch (_) {}
    await WidgetService.update(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    UISfx.enabled = s.sfxEnabled;
    final l = L(s.lang);
    var tid = s.theme;
    if (s.themeMode == 'light') tid = 'light';
    if (s.themeMode == 'auto') {
      final b = View.of(context).platformDispatcher.platformBrightness;
      tid = b == Brightness.light ? 'light' : (s.theme == 'light' ? 'midnight' : s.theme);
    }
    if (s.themeMode == 'dark' && tid == 'light') tid = 'midnight';
    final t = MTheme.byId(tid);
    return LScope(
      l: l,
      child: MaterialApp(
        navigatorKey: navKey,
        title: 'صدقة',
        debugShowCheckedModeBanner: false,
        theme: t.data(l.rtl),
        locale: Locale(s.lang == 'ur' ? 'ur' : s.lang),
        supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr'), Locale('tr'), Locale('ur'), Locale('id')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, child) => Directionality(
          textDirection: l.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        home: _splash
          ? SplashScreen(onDone: () => setState(() => _splash = false))
          : (_memorial ? MemorialScreen(onDone: () => setState(() => _memorial = false)) : const Shell()),
      ),
    );
  }
}
