import 'dart:math';
import 'package:geolocator/geolocator.dart';

/// ============================================================
/// Geofence Service - Location-based attendance validation
/// ============================================================
class GeofenceService {
  /// Check if user is within allowed radius from office location
  Future<bool> isWithinGeofence({
    required double officeLat,
    required double officeLng,
    required double radiusMeters,
  }) async {
    try {
      // Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      // Calculate distance
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        officeLat,
        officeLng,
      );

      // Check if within radius
      return distance <= radiusMeters;
    } catch (e) {
      return false;
    }
  }

  /// Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      // Check permission
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  /// Calculate distance between two points in meters
  double calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check location permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Get address from coordinates (reverse geocoding)
  /// Note: Requires geocoding package for full functionality
  Future<String?> getAddressFromCoordinates(double lat, double lng) async {
    // Simplified - returns coordinates as string
    // For full address, add geocoding package
    return 'Lat: $lat, Lng: $lng';
  }

  /// Calculate radius from coordinates (for map display)
  static Map<String, double> calculateBounds(
    double centerLat,
    double centerLng,
    double radiusMeters,
  ) {
    // Earth's radius in meters
    const double earthRadius = 6371000;

    // Calculate lat/lng differences
    double latDelta = (radiusMeters / earthRadius) * (180 / pi);
    double lngDelta =
        (radiusMeters / earthRadius) * (180 / pi) / cos(centerLat * pi / 180);

    return {
      'north': centerLat + latDelta,
      'south': centerLat - latDelta,
      'east': centerLng + lngDelta,
      'west': centerLng - lngDelta,
    };
  }
}
