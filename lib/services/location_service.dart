import 'package:geolocator/geolocator.dart';
import 'storage_service.dart';
import '../data/cities.dart';
import '../l10n/strings.dart';

class LocationResult {
  final bool success;
  final String message;
  LocationResult(this.success, this.message);
}

/// Hybrid location: fetch GPS once, then everything runs offline from the
/// saved coordinates. A manual refresh re-fetches when the user travels.
class LocationService {
  final StorageService _storage = StorageService();

  Future<LocationResult> fetchAndSave() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationResult(false, tr('loc_service_disabled'));
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return LocationResult(false, tr('loc_denied'));
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationResult(
          false, tr('loc_denied_forever'));
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      // Name the place after the nearest city in the list, unless even that one
      // is far away.
      final near = nearestCity(pos.latitude, pos.longitude);
      final name = near.km <= 120 ? near.city.ar : kUnnamedPlace;
      await _storage.saveLocation(pos.latitude, pos.longitude, name);
      return LocationResult(true, trp('loc_updated', {'city': displayCity(name)}));
    } catch (e) {
      return LocationResult(false, tr('loc_failed') + e.toString());
    }
  }
}
