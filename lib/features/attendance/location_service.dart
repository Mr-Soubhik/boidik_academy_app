import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationReading {
  const LocationReading({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.isMocked,
    required this.readAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;
  final bool isMocked;
  final DateTime readAt;
}

/// A problem the teacher can understand and fix, such as GPS being switched off.
class LocationProblem implements Exception {
  const LocationProblem(this.message);

  final String message;
}

class LocationService {
  LocationService._();

  /// Takes a fresh GPS reading. The server decides whether it is close enough to the institute.
  static Future<LocationReading> read() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationProblem('Location is switched off. Turn on GPS on your phone.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationProblem('Location permission was not allowed.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationProblem(
        'Location permission is blocked. Allow it for this app in your phone settings.',
      );
    }

    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationReading(
        latitude: p.latitude,
        longitude: p.longitude,
        accuracyM: p.accuracy,
        isMocked: p.isMocked,
        readAt: p.timestamp,
      );
    } on TimeoutException {
      throw const LocationProblem(
        'Could not get a GPS fix. Try near a window or outside, then save again.',
      );
    } catch (_) {
      throw const LocationProblem('Could not read your location.');
    }
  }
}
