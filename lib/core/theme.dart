import 'package:flutter/material.dart';
import '../widgets/royal.dart';

/// Design tokens for the three MITHAN themes.
class MTheme {
  final String id;
  final String nameAr, nameEn;
  final Brightness brightness;
  final Color bg, bg2, card, gold, gold2, text, text2, success, warning, danger, accent;
  const MTheme({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.brightness,
    required this.bg,
    required this.bg2,
    required this.card,
    required this.gold,
    required this.gold2,
    required this.text,
    required this.text2,
    required this.accent,
    this.success = const Color(0xFF55B88A),
    this.warning = const Color(0xFFE8AA58),
    this.danger = const Color(0xFFD96B70),
  });

  /// Royal night gold: the current default design (picked by the user).
  static const royal = MTheme(
    id: 'royal', nameAr: 'ذهب ملكي', nameEn: 'Royal Gold',
    brightness: Brightness.dark,
    bg: Color(0xFF0A1220), bg2: Color(0xFF0F1B2F), card: Color(0xFF14233B),
    gold: Color(0xFFE0BD72), gold2: Color(0xFF9E7B38),
    text: Colors.white, text2: Color(0xFF9AA7BC), accent: Color(0xFF2FA37A),
  );
  static const midnight = MTheme(
    id: 'midnight', nameAr: 'ذهب منتصف الليل', nameEn: 'Midnight Gold',
    brightness: Brightness.dark,
    bg: Color(0xFF0B1424), bg2: Color(0xFF111F34), card: Color(0xFF192A42),
    gold: Color(0xFFD9B66F), gold2: Color(0xFFB99450),
    text: Color(0xFFF5F3ED), text2: Color(0xFFA8B2C2), accent: Color(0xFF1F7A5C),
  );
  static const light = MTheme(
    id: 'light', nameAr: 'نور صافٍ', nameEn: 'Pure Light',
    brightness: Brightness.light,
    bg: Color(0xFFF7F4EC), bg2: Color(0xFFEFEADD), card: Color(0xFFFFFFFF),
    gold: Color(0xFF9C7A2E), gold2: Color(0xFFB99450),
    text: Color(0xFF14202F), text2: Color(0xFF5B6778), accent: Color(0xFF0F6B4F),
  );
  static const emerald = MTheme(
    id: 'emerald', nameAr: 'سكينة الزمرد', nameEn: 'Emerald Serenity',
    brightness: Brightness.dark,
    bg: Color(0xFF06231C), bg2: Color(0xFF0A3228), card: Color(0xFF0F4132),
    gold: Color(0xFFE2C27D), gold2: Color(0xFFB99450),
    text: Color(0xFFF3F1E8), text2: Color(0xFF9DBBB0), accent: Color(0xFF2FA37A),
  );
  static const all = [royal, midnight, light, emerald];
  static MTheme byId(String id) => all.firstWhere((t) => t.id == id, orElse: () => royal);

  bool get isRoyal => id == 'royal';
  bool get dark => brightness == Brightness.dark;
  Color get onGold => dark ? const Color(0xFF0A1220) : Colors.white;
  List<BoxShadow> get shadow => [
        BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
            blurRadius: 18, offset: const Offset(0, 8)),
      ];

  ThemeData data(bool rtl) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: gold, brightness: brightness,
    ).copyWith(
      primary: gold, onPrimary: onGold, surface: card, onSurface: text,
      secondary: accent, error: danger, surfaceContainerHighest: bg2,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: isRoyal ? Colors.transparent : bg,
      pageTransitionsTheme: isRoyal
          ? const PageTransitionsTheme(builders: {
              TargetPlatform.android: RoyalTransitions(),
              TargetPlatform.iOS: RoyalTransitions(),
              TargetPlatform.linux: RoyalTransitions(),
            })
          : null,
      canvasColor: bg,
      textTheme: base.textTheme.apply(fontFamily: 'Cairo', bodyColor: text, displayColor: text),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Cairo'),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0,
        foregroundColor: text, centerTitle: true,
        titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w700, color: text),
      ),
      cardTheme: CardThemeData(color: card, elevation: 0, margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      dividerColor: text2.withValues(alpha: 0.15),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? gold : text2),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? gold.withValues(alpha: 0.35) : text2.withValues(alpha: 0.2)),
      ),
      sliderTheme: SliderThemeData(activeTrackColor: gold, thumbColor: gold, inactiveTrackColor: text2.withValues(alpha: 0.25)),
      snackBarTheme: SnackBarThemeData(
          backgroundColor: card, contentTextStyle: TextStyle(fontFamily: 'Cairo', color: text),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      dialogTheme: DialogThemeData(backgroundColor: isRoyal ? const Color(0xFF14233B) : card,
          titleTextStyle: isRoyal ? TextStyle(fontFamily: 'Amiri', fontSize: 25, fontWeight: FontWeight.w700, color: gold) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: BorderSide(color: isRoyal ? gold.withValues(alpha: .35) : Colors.transparent))),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: bg2,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg2, indicatorColor: isRoyal ? Colors.white.withValues(alpha: 0.09) : gold.withValues(alpha: 0.18), height: 68, surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w600,
            color: s.contains(WidgetState.selected) ? gold : text2)),
        iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: s.contains(WidgetState.selected) ? gold : text2)),
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              backgroundColor: gold, foregroundColor: onGold,
              textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              foregroundColor: gold, side: BorderSide(color: gold.withValues(alpha: 0.5)),
              textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: gold, textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600))),
      inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          hintStyle: TextStyle(color: text2)),
      chipTheme: ChipThemeData(
          backgroundColor: card, selectedColor: gold.withValues(alpha: 0.25),
          labelStyle: TextStyle(fontFamily: 'Cairo', color: text), side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    );
  }
}
