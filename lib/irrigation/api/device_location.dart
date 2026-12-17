import 'package:geolocator/geolocator.dart';

/// The phone's current position, or null when location is off, permission
/// is refused, or no fix arrives in time. Never throws.
Future<Position?> currentPosition({bool askPermission = true}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && askPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
  } catch (_) {
    return null;
  }
}
