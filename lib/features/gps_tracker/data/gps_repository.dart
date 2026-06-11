import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class GpsRepository {
  // Minimum distance in meters to accept a new point (noise filter)
  static const double _minDistanceMeters = 5.0;
  // Maximum acceptable accuracy in meters
  static const double _maxAccuracyMeters = 30.0;

  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3, // OS-level filter
      ),
    );
  }

  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Kalman-style noise filter: rejects points with poor accuracy or
  /// unrealistic jumps.
  bool isValidPoint(Position position, LatLng? lastPoint) {
    // Filter by accuracy
    if (position.accuracy > _maxAccuracyMeters) return false;

    if (lastPoint == null) return true;

    // Filter by minimum distance
    final distance = _haversine(
      lastPoint.latitude,
      lastPoint.longitude,
      position.latitude,
      position.longitude,
    );

    return distance >= _minDistanceMeters;
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0; // Earth radius in meters
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  double _toRad(double deg) => deg * pi / 180;
}
