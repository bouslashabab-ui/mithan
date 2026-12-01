import 'package:home_widget/home_widget.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import 'prayer_service.dart';

/// Pushes the next-prayer data to the Android home-screen widget.
class WidgetService {
  static const androidName = 'MithanWidgetProvider';

  static Future<void> update(AppSettings s) async {
    try {
      final now = DateTime.now().toUtc();
      final l = L(s.lang);
      final next = computeNext(s, now);
      final wall = next.day.wall(next.at);
      await HomeWidget.saveWidgetData<String>('next_name', l.s(prayerNamesAr[next.index], prayerNamesEn[next.index]));
      await HomeWidget.saveWidgetData<String>('next_time', fmt12(wall, ar: l.ar));
      await HomeWidget.saveWidgetData<int>('next_epoch', next.at.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<String>('city', s.cityName);
      final day = PrayerService.today(s, now);
      for (final i in [0, 2, 3, 4, 5]) {
        await HomeWidget.saveWidgetData<String>('t$i', fmt12(day.wall(day.times.all[i]), ar: l.ar));
      }
      await HomeWidget.updateWidget(androidName: androidName);
    } catch (_) {}
  }
}
