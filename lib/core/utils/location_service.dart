import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Suggested address parts for a map position.
class PlaceGuess {
  const PlaceGuess({this.street, this.area, this.city, this.state, this.country});
  final String? street;
  final String? area;
  final String? city;
  final String? state;
  final String? country;
}

abstract final class LocationService {
  /// Current position, asking for permission when needed.
  static Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException('Turn on location services to use your current location.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('Location permission was denied. You can move the map pin instead.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException('Location is blocked for this app. Enable it in settings, or move the pin.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
    );
  }

  /// Reverse geocoding via the platform geocoder (Android / iOS only). Returns null when unavailable.
  static Future<PlaceGuess?> describe(double lat, double lng) async {
    if (kIsWeb) return null;
    try {
      final marks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (marks.isEmpty) return null;
      final p = marks.first;
      String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
      return PlaceGuess(
        street: clean(p.thoroughfare) ?? clean(p.street),
        area: clean(p.subLocality),
        city: clean(p.locality) ?? clean(p.subAdministrativeArea),
        state: clean(p.administrativeArea),
        country: clean(p.country),
      );
    } catch (_) {
      return null;
    }
  }
}
