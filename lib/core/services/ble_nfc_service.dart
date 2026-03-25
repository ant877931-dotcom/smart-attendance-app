import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// BLE & NFC Check-in Service
///
/// Features:
/// - BLE (Bluetooth Low Energy) beacon detection
/// - NFC tag reading for attendance
/// - Alternative check-in methods
/// - Beacon management for locations
/// ============================================================
class BleNfcService {
  static final BleNfcService _instance = BleNfcService._internal();
  factory BleNfcService() => _instance;
  BleNfcService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // NFC/BLE state
  bool _isNfcAvailable = false;
  bool _isBleAvailable = false;
  bool _isScanning = false;

  // Beacon configuration
  static const String _defaultBeaconUuid = 'YOUR_BEACON_UUID';
  static const int _defaultBeaconMajor = 1;
  static const int _defaultBeaconMinor = 1;
  static const double _defaultBeaconDistance = 5.0; // meters

  // Stream controllers
  final _bleBeaconController = StreamController<BleBeacon>.broadcast();
  final _nfcTagController = StreamController<NfcTag>.broadcast();

  /// Stream of detected BLE beacons
  Stream<BleBeacon> get beaconStream => _bleBeaconController.stream;

  /// Stream of detected NFC tags
  Stream<NfcTag> get nfcStream => _nfcTagController.stream;

  /// Check if NFC is available on device
  Future<bool> isNfcAvailable() async {
    // Note: Actual NFC availability check requires platform-specific code
    // This is a placeholder
    try {
      // Check if device supports NFC
      // For Android: use NFC adapter
      // For iOS: use Core NFC
      _isNfcAvailable = false; // Default to false
      return _isNfcAvailable;
    } catch (e) {
      debugPrint("Error checking NFC availability: $e");
      return false;
    }
  }

  /// Check if BLE is available on device
  Future<bool> isBleAvailable() async {
    // Note: Actual BLE availability check requires platform-specific code
    try {
      // Check if device supports BLE
      _isBleAvailable = true; // Default to true for most modern devices
      return _isBleAvailable;
    } catch (e) {
      debugPrint("Error checking BLE availability: $e");
      return false;
    }
  }

  /// Start BLE scanning for beacons
  Future<void> startBleScanning() async {
    if (_isScanning) return;

    try {
      _isScanning = true;
      debugPrint("BLE scanning started");

      // Note: Actual BLE scanning requires flutter_blue_plus or similar
      // This is a placeholder for the concept

      // Simulate beacon detection for demo
      _simulateBeaconDetection();
    } catch (e) {
      debugPrint("Error starting BLE scanning: $e");
      _isScanning = false;
    }
  }

  /// Stop BLE scanning
  Future<void> stopBleScanning() async {
    if (!_isScanning) return;

    try {
      _isScanning = false;
      debugPrint("BLE scanning stopped");
    } catch (e) {
      debugPrint("Error stopping BLE scanning: $e");
    }
  }

  /// Simulate beacon detection for demo purposes
  void _simulateBeaconDetection() {
    // This is just for demonstration
    // In production, use actual BLE scanning
    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_isScanning) {
        timer.cancel();
        return;
      }

      // Emit a demo beacon
      final beacon = BleBeacon(
        uuid: _defaultBeaconUuid,
        major: _defaultBeaconMajor,
        minor: _defaultBeaconMinor,
        rssi: -65,
        distance: 2.0,
        timestamp: DateTime.now(),
      );

      _bleBeaconController.add(beacon);
    });
  }

  /// Verify beacon for attendance check-in
  Future<BleVerificationResult> verifyBeacon({
    required BleBeacon beacon,
    required String activityId,
  }) async {
    try {
      // Get activity's beacon configuration
      final activity = await _supabase
          .from('activities')
          .select('*')
          .eq('id', activityId)
          .maybeSingle();

      if (activity == null) {
        return BleVerificationResult(
          isValid: false,
          message: "Activity not found",
        );
      }

      // Check if beacon UUID matches
      final requiredUuid = activity['beacon_uuid'] as String?;
      if (requiredUuid != null && beacon.uuid != requiredUuid) {
        return BleVerificationResult(
          isValid: false,
          message: "Invalid beacon location",
        );
      }

      // Check beacon major/minor if configured
      final requiredMajor = activity['beacon_major'] as int?;
      final requiredMinor = activity['beacon_minor'] as int?;

      if (requiredMajor != null && beacon.major != requiredMajor) {
        return BleVerificationResult(
          isValid: false,
          message: "Invalid beacon zone",
        );
      }

      if (requiredMinor != null && beacon.minor != requiredMinor) {
        return BleVerificationResult(
          isValid: false,
          message: "Invalid beacon ID",
        );
      }

      // Check distance
      final maxDistance =
          (activity['beacon_distance'] as num?)?.toDouble() ??
          _defaultBeaconDistance;

      if (beacon.distance > maxDistance) {
        return BleVerificationResult(
          isValid: false,
          message:
              "Too far from beacon (${beacon.distance.toStringAsFixed(1)}m)",
        );
      }

      return BleVerificationResult(
        isValid: true,
        message: "Beacon verified successfully",
      );
    } catch (e) {
      debugPrint("Error verifying beacon: $e");
      return BleVerificationResult(isValid: false, message: "Error: $e");
    }
  }

  /// Read NFC tag for attendance
  Future<NfcVerificationResult> readNfcTag(String tagId) async {
    try {
      // Verify NFC tag against database
      final beacon = await _supabase
          .from('beacons')
          .select('*')
          .eq('nfc_tag_id', tagId)
          .maybeSingle();

      if (beacon == null) {
        return NfcVerificationResult(
          isValid: false,
          message: "NFC tag not registered",
          activityId: null,
        );
      }

      // Get associated activity
      final activityId = beacon['activity_id'];

      return NfcVerificationResult(
        isValid: true,
        message: "NFC tag verified",
        activityId: activityId?.toString(),
      );
    } catch (e) {
      debugPrint("Error reading NFC tag: $e");
      return NfcVerificationResult(
        isValid: false,
        message: "Error: $e",
        activityId: null,
      );
    }
  }

  /// Register a new beacon for an activity
  Future<bool> registerBeacon({
    required String activityId,
    required String beaconUuid,
    required int major,
    required int minor,
    double? maxDistance,
  }) async {
    try {
      await _supabase.from('beacons').insert({
        'activity_id': activityId,
        'beacon_uuid': beaconUuid,
        'beacon_major': major,
        'beacon_minor': minor,
        'beacon_distance': maxDistance ?? _defaultBeaconDistance,
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      debugPrint("Error registering beacon: $e");
      return false;
    }
  }

  /// Register NFC tag for an activity
  Future<bool> registerNfcTag({
    required String activityId,
    required String nfcTagId,
    String? locationName,
  }) async {
    try {
      await _supabase.from('beacons').insert({
        'activity_id': activityId,
        'nfc_tag_id': nfcTagId,
        'location_name': locationName,
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      debugPrint("Error registering NFC tag: $e");
      return false;
    }
  }

  /// Get all registered beacons
  Future<List<Map<String, dynamic>>> getRegisteredBeacons() async {
    try {
      final response = await _supabase
          .from('beacons')
          .select('*')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error getting beacons: $e");
      return [];
    }
  }

  /// Delete a beacon
  Future<bool> deleteBeacon(int beaconId) async {
    try {
      await _supabase.from('beacons').delete().eq('id', beaconId);

      return true;
    } catch (e) {
      debugPrint("Error deleting beacon: $e");
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _bleBeaconController.close();
    _nfcTagController.close();
  }
}

/// BLE Beacon model
class BleBeacon {
  final String uuid;
  final int major;
  final int minor;
  final int rssi;
  final double distance;
  final DateTime timestamp;

  BleBeacon({
    required this.uuid,
    required this.major,
    required this.minor,
    required this.rssi,
    required this.distance,
    required this.timestamp,
  });
}

/// BLE Verification result
class BleVerificationResult {
  final bool isValid;
  final String message;

  BleVerificationResult({required this.isValid, required this.message});
}

/// NFC Verification result
class NfcVerificationResult {
  final bool isValid;
  final String message;
  final String? activityId;

  NfcVerificationResult({
    required this.isValid,
    required this.message,
    this.activityId,
  });
}

/// NFC Tag model (placeholder)
class NfcTag {
  final String id;
  final String? data;
  final DateTime timestamp;

  NfcTag({required this.id, this.data, required this.timestamp});
}
