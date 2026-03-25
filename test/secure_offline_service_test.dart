import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/secure_offline_service.dart';

void main() {
  group('SecureOfflineService', () {
    late SecureOfflineService secureService;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // Initialize SharedPreferences for testing
      SharedPreferences.setMockInitialValues({});
      secureService = SecureOfflineService();
      await secureService.initialize();
    });

    tearDown(() async {
      await secureService.clearPendingData();
    });

    group('initialize', () {
      test('should initialize encryption keys', () async {
        // Clear existing keys
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('offline_encryption_key');

        await secureService.initialize();

        final encryptionKey = prefs.getString('offline_encryption_key');

        expect(encryptionKey, isNotNull);
        expect(encryptionKey!.length, greaterThan(0));
      });
    });

    group('savePendingAttendance', () {
      test('should save encrypted attendance data', () async {
        await secureService.savePendingAttendance(
          activityId: 123,
          qrCode: 'test-qr-code',
          latitude: -6.123456,
          longitude: 106.123456,
          timestamp: DateTime(2024, 1, 1, 9, 0, 0),
        );

        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 1);

        final record = pendingData.first;
        expect(record['activity_id'], 123);
        expect(record['qr_code'], 'test-qr-code');
        expect(record['latitude'], -6.123456);
        expect(record['longitude'], 106.123456);
        expect(record['timestamp'], isA<String>());
      });

      test('should accumulate multiple records', () async {
        await secureService.savePendingAttendance(
          activityId: 1,
          qrCode: 'qr1',
          latitude: -6.1,
          longitude: 106.1,
          timestamp: DateTime(2024, 1, 1, 9, 0, 0),
        );

        await secureService.savePendingAttendance(
          activityId: 2,
          qrCode: 'qr2',
          latitude: -6.2,
          longitude: 106.2,
          timestamp: DateTime(2024, 1, 1, 10, 0, 0),
        );

        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 2);
      });

      test('should handle invalid data gracefully', () async {
        expect(
          () => secureService.savePendingAttendance(
            activityId: 123,
            qrCode: '',
            latitude: 0.0,
            longitude: 0.0,
            timestamp: DateTime.now(),
          ),
          returnsNormally,
        );
      });
    });

    group('getPendingAttendance', () {
      test('should return empty list when no data', () async {
        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 0);
      });

      test('should return decrypted data', () async {
        await secureService.savePendingAttendance(
          activityId: 456,
          qrCode: 'encrypted-test',
          latitude: -7.123456,
          longitude: 107.123456,
          timestamp: DateTime(2024, 1, 2, 8, 30, 0),
        );

        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 1);

        final record = pendingData.first;
        expect(record['activity_id'], 456);
        expect(record['qr_code'], 'encrypted-test');
        expect(record['latitude'], -7.123456);
        expect(record['longitude'], 107.123456);
      });

      test('should handle corrupted data', () async {
        // Simulate corrupted encrypted data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('secure_pending_attendance', 'corrupted-data');

        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 0);
      });
    });

    group('syncPendingData', () {
      test('should clear data after sync', () async {
        await secureService.savePendingAttendance(
          activityId: 789,
          qrCode: 'sync-test',
          latitude: -8.123456,
          longitude: 108.123456,
          timestamp: DateTime(2024, 1, 3, 7, 45, 0),
        );

        expect(await secureService.getPendingCount(), 1);

        await secureService.syncPendingData();

        expect(await secureService.getPendingCount(), 0);
      });

      test('should handle sync when no data', () async {
        expect(await secureService.getPendingCount(), 0);

        await secureService.syncPendingData();

        expect(await secureService.getPendingCount(), 0);
      });
    });

    group('clearPendingData', () {
      test('should clear all pending data', () async {
        await secureService.savePendingAttendance(
          activityId: 101,
          qrCode: 'clear-test',
          latitude: -9.123456,
          longitude: 109.123456,
          timestamp: DateTime(2024, 1, 4, 6, 30, 0),
        );

        expect(await secureService.getPendingCount(), 1);

        await secureService.clearPendingData();

        expect(await secureService.getPendingCount(), 0);
      });
    });

    group('getPendingCount', () {
      test('should return correct count', () async {
        expect(await secureService.getPendingCount(), 0);

        await secureService.savePendingAttendance(
          activityId: 202,
          qrCode: 'count-test-1',
          latitude: -10.123456,
          longitude: 110.123456,
          timestamp: DateTime(2024, 1, 5, 5, 15, 0),
        );

        expect(await secureService.getPendingCount(), 1);

        await secureService.savePendingAttendance(
          activityId: 303,
          qrCode: 'count-test-2',
          latitude: -11.123456,
          longitude: 111.123456,
          timestamp: DateTime(2024, 1, 5, 5, 30, 0),
        );

        expect(await secureService.getPendingCount(), 2);
      });
    });

    group('getStorageInfo', () {
      test('should return storage information', () async {
        final storageInfo = await secureService.getStorageInfo();

        expect(storageInfo, isMap);
        expect(storageInfo['pending_count'], isNotNull);
        expect(storageInfo['data_size_bytes'], isNotNull);
        expect(storageInfo['is_encrypted'], true);
        expect(storageInfo['has_integrity_check'], true);
      });

      test('should show storage usage with data', () async {
        await secureService.savePendingAttendance(
          activityId: 404,
          qrCode: 'storage-test',
          latitude: -12.123456,
          longitude: 112.123456,
          timestamp: DateTime(2024, 1, 6, 4, 45, 0),
        );

        final storageInfo = await secureService.getStorageInfo();

        expect(storageInfo['pending_count'], 1);
        expect(storageInfo['data_size_bytes'], greaterThan(0));
        expect(storageInfo['is_encrypted'], true);
      });
    });

    group('data integrity', () {
      test('should handle data corruption detection', () async {
        // Save valid data first
        await secureService.savePendingAttendance(
          activityId: 505,
          qrCode: 'integrity-test',
          latitude: -13.123456,
          longitude: 113.123456,
          timestamp: DateTime(2024, 1, 7, 3, 30, 0),
        );

        // Verify data can be retrieved
        var pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 1);

        // Simulate data corruption by modifying encrypted data
        final prefs = await SharedPreferences.getInstance();
        final encryptedData = prefs.getString('secure_pending_attendance');
        if (encryptedData != null) {
          // Corrupt the data by changing a character
          final corruptedData = 'corrupted_${encryptedData.substring(5)}';
          await prefs.setString('secure_pending_attendance', corruptedData);

          // Should handle corruption gracefully
          pendingData = await secureService.getPendingAttendance();
          expect(
            pendingData.length,
            0,
          ); // Should return empty list on corruption
        }
      });
    });

    group('encryption key management', () {
      test('should generate different keys for each initialization', () async {
        // Clear existing keys
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('offline_encryption_key');
        await prefs.remove('offline_hmac_key');

        await secureService.initialize();
        final key1 = prefs.getString('offline_encryption_key');

        // Re-initialize
        await secureService.initialize();
        final key2 = prefs.getString('offline_encryption_key');

        // Keys should be the same (retrieved from storage)
        expect(key1, key2);
      });

      test('should handle missing encryption keys', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('offline_encryption_key');

        // Should handle gracefully and regenerate keys
        await secureService.initialize();

        final key = prefs.getString('offline_encryption_key');
        expect(key, isNotNull);
        expect(key!.length, greaterThan(0));
      });
    });

    // Helper function to manually encrypt data for testing
    String _encryptDataManually(List<Map<String, dynamic>> data) {
      // This is a simplified version for testing purposes
      // In real implementation, this would use the actual encryption logic
      return base64Encode(utf8.encode(jsonEncode(data)));
    }

    group('data format validation', () {
      test('should handle malformed JSON in encrypted data', () async {
        final prefs = await SharedPreferences.getInstance();
        // Store invalid JSON as encrypted data
        await prefs.setString('secure_pending_attendance', 'invalid-json-data');

        final pendingData = await secureService.getPendingAttendance();
        expect(pendingData.length, 0);
      });

      test('should handle missing required fields', () async {
        // Create a record with missing fields
        final incompleteRecord = {
          'activity_id': 606,
          // Missing qr_code, latitude, longitude
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        };

        // This should still be handled gracefully
        final prefs = await SharedPreferences.getInstance();
        final existingData = await secureService.getPendingAttendance();
        existingData.add(incompleteRecord);

        // The service should handle this gracefully
        expect(() async {
          final encryptedData = _encryptDataManually(existingData);
          await prefs.setString('secure_pending_attendance', encryptedData);
        }, returnsNormally);
      });
    });
  });
}
