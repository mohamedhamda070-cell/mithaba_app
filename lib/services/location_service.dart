import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double lat;
  final double lng;
  final String? label;
  const LocationResult(this.lat, this.lng, [this.label]);
}

class LocationService {
  /// يرجع الإحداثيات أو null لو المستخدم رفض أو الـGPS مقفول
  static Future<LocationResult?> current() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LocationResult(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }
}
