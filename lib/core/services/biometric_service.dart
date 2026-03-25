import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// ============================================================
/// Biometric Service - Handles biometric authentication
/// ============================================================
class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Storage keys
  static const String _emailKey = 'secure_email';
  static const String _passwordKey = 'secure_pass';

  /// Check if device supports biometric authentication
  Future<bool> isBiometricAvailable() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } catch (e) {
      debugPrint("Biometric availability check error: $e");
      return false;
    }
  }

  /// Authenticate user with fingerprint
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Scan sidik jari untuk masuk',
      );
    } catch (e) {
      debugPrint("Biometric authentication error: $e");
      return false;
    }
  }

  /// Save credentials securely
  Future<void> saveCredentials(String email, String password) async {
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _passwordKey, value: password);
  }

  /// Get stored credentials
  Future<Map<String, String>?> getCredentials() async {
    String? email = await _storage.read(key: _emailKey);
    String? password = await _storage.read(key: _passwordKey);

    if (email != null && password != null) {
      return {'email': email, 'password': password};
    }
    return null;
  }

  /// Clear stored credentials (logout)
  Future<void> clearCredentials() async {
    await _storage.deleteAll();
  }
}
