import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../services/ui_sfx.dart';
import 'home_screen.dart';
import 'prayer_screen.dart';
import 'quran_screen.dart';
import 'adhkar_screen.dart';
import 'more_screen.dart';
import 'classic/home_classic.dart';
import 'classic/prayer_classic.dart';
import '../widgets/common.dart';

class TabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void set(int v) => state = v;
}

final tabProvider = NotifierProvider<TabNotifier, int>(TabNotifier.new);

class Shell extends ConsumerWidget {
  const Shell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final i = ref.watch(tabProvider);
    ref.watch(settingsProvider);
    final royal = mt(context).isRoyal;
    final pages = [royal ? const HomeScreen() : const HomeScreenClassic(), royal ? const PrayerScreen() : const PrayerScreenClassic(), const QuranHome(), const AdhkarHome(), const MoreScreen()];
    return Scaffold(
      body: IndexedStack(index: i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) { if (v != i) UISfx.swoosh(); ref.read(tabProvider.notifier).set(v); },
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: l.s('الرئيسية', 'Home')),
          NavigationDestination(icon: const Icon(Icons.access_time), selectedIcon: const Icon(Icons.access_time_filled), label: l.s('المواقيت', 'Prayer')),
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: l.s('القرآن', 'Quran')),
          NavigationDestination(icon: const Icon(Icons.favorite_border), selectedIcon: const Icon(Icons.favorite), label: l.s('الأذكار', 'Adhkar')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view_rounded), label: l.s('المزيد', 'More')),
        ],
      ),
    );
  }
}
