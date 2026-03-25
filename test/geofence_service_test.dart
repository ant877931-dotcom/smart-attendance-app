import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/services/geofence_service.dart';

void main() {
  group('GeofenceService', () {
    late GeofenceService geofenceService;

    setUp(() {
      geofenceService = GeofenceService();
    });

    test('calculateDistance returns correct distance', () {
      // Jakarta (-6.2088, 106.8456) to Bandung (-6.9148, 107.6091)
      final distance = geofenceService.calculateDistance(
        -6.2088,
        106.8456,
        -6.9148,
        107.6091,
      );
      // Approximately 123km
      expect(distance, greaterThan(100000));
      expect(distance, lessThan(150000));
    });

    test('getCurrentLocation returns location', () async {
      final location = await geofenceService.getCurrentLocation();
      expect(location, isA<Map<String, dynamic>?>());
    });
  });
}
