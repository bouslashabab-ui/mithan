import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';

enum GpsResult { ok, serviceOff, denied, deniedForever, error }

class GpsFix {
  final GpsResult result;
  final double lat, lng;
  final String tz;
  const GpsFix(this.result, {this.lat = 0, this.lng = 0, this.tz = ''});
}

/// GPS is only touched when the user explicitly asks (permission requested on demand).
class LocationService {
  static Future<GpsFix> detect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return const GpsFix(GpsResult.serviceOff);
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return const GpsFix(GpsResult.denied);
      if (perm == LocationPermission.deniedForever) return const GpsFix(GpsResult.deniedForever);
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 25)));
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return const GpsFix(GpsResult.error);
      String tzName = '';
      try {
        tzName = (await FlutterTimezone.getLocalTimezone()).identifier;
      } catch (_) {}
      return GpsFix(GpsResult.ok, lat: pos.latitude, lng: pos.longitude, tz: tzName);
    } catch (_) {
      return const GpsFix(GpsResult.error);
    }
  }

  static Future<void> openAppSettings() => Geolocator.openAppSettings();
  static Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}
