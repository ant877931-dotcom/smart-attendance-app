import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// TWO FACTOR AUTHENTICATION SERVICE
///
/// Implements TOTP (Time-based One-Time Password) like Google Authenticator
/// Features:
/// - QR code setup for authenticator apps
/// - Manual secret entry
/// - Backup codes
/// - Recovery options
/// ============================================================
class TwoFactorService {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final SupabaseClient _supabase = Supabase.instance.client;

  // Storage keys
  static const String _secretKey = '2fa_secret';
  static const String _backupCodesKey = '2fa_backup_codes';
  static const String _enabledKey = '2fa_enabled';
  static const String _trustedDevicesKey = '2fa_trusted_devices';

  // TOTP settings
  static const int _digits = 6;
  static const int _period = 30; // seconds
  static const String _algorithm = 'SHA1';

  // Singleton
  static final TwoFactorService _instance = TwoFactorService._internal();
  factory TwoFactorService() => _instance;
  TwoFactorService._internal();

  /// Generate a new secret for 2FA setup
  Future<String> generateSecret() async {
    final random = Random.secure();
    final values = List<int>.generate(20, (i) => random.nextInt(256));
    final secret = base32Encode(values);

    await _secureStorage.write(key: _secretKey, value: secret);
    return secret;
  }

  /// Get the current secret
  Future<String?> getSecret() async {
    return await _secureStorage.read(key: _secretKey);
  }

  /// Check if 2FA is enabled
  Future<bool> isEnabled() async {
    final enabled = await _secureStorage.read(key: _enabledKey);
    return enabled == 'true';
  }

  /// Enable 2FA for the user
  Future<bool> enable2FA(String userId, String code) async {
    try {
      // Verify the code first
      final isValid = await verifyCode(code);
      if (!isValid) {
        debugPrint('❌ Invalid verification code');
        return false;
      }

      // Generate backup codes
      final backupCodes = _generateBackupCodes();

      // Store backup codes securely
      await _secureStorage.write(
        key: _backupCodesKey,
        value: jsonEncode(backupCodes),
      );

      // Mark 2FA as enabled
      await _secureStorage.write(key: _enabledKey, value: 'true');

      // Save to user profile in database
      await _supabase
          .from('user_profiles')
          .update({
            'two_factor_enabled': true,
            'two_factor_secret': await getSecret(),
          })
          .eq('id', userId);

      debugPrint('✅ 2FA enabled successfully');
      return true;
    } catch (e) {
      debugPrint('❌ Error enabling 2FA: $e');
      return false;
    }
  }

  /// Disable 2FA (requires current password)
  Future<bool> disable2FA(String userId, String password) async {
    try {
      // Verify password first
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      // Sign in to verify password
      final response = await _supabase.auth.signInWithPassword(
        email: user.email ?? '',
        password: password,
      );

      if (response.session == null) {
        debugPrint('❌ Invalid password');
        return false;
      }

      // Clear all 2FA data
      await _secureStorage.delete(key: _secretKey);
      await _secureStorage.delete(key: _backupCodesKey);
      await _secureStorage.delete(key: _enabledKey);
      await _secureStorage.delete(key: _trustedDevicesKey);

      // Update database
      await _supabase
          .from('user_profiles')
          .update({'two_factor_enabled': false, 'two_factor_secret': null})
          .eq('id', userId);

      debugPrint('✅ 2FA disabled successfully');
      return true;
    } catch (e) {
      debugPrint('❌ Error disabling 2FA: $e');
      return false;
    }
  }

  /// Verify a TOTP code
  Future<bool> verifyCode(String code) async {
    try {
      final secret = await getSecret();
      if (secret == null) {
        debugPrint('❌ No secret found');
        return false;
      }

      // Check current code
      final currentCode = _generateTOTP(secret);
      if (currentCode == code) {
        return true;
      }

      // Check previous code (for time drift)
      final previousCode = _generateTOTP(secret, _getTimeStep() - 1);
      if (previousCode == code) {
        return true;
      }

      // Check backup codes
      final isBackupCode = await _verifyBackupCode(code);
      if (isBackupCode) {
        return true;
      }

      debugPrint('❌ Invalid code');
      return false;
    } catch (e) {
      debugPrint('❌ Error verifying code: $e');
      return false;
    }
  }

  /// Verify backup code
  Future<bool> _verifyBackupCode(String code) async {
    final stored = await _secureStorage.read(key: _backupCodesKey);
    if (stored == null) return false;

    final List<dynamic> codes = jsonDecode(stored);
    final index = codes.indexOf(code);

    if (index != -1) {
      // Remove used backup code
      codes.removeAt(index);
      await _secureStorage.write(
        key: _backupCodesKey,
        value: jsonEncode(codes),
      );
      debugPrint('✅ Backup code used');
      return true;
    }

    return false;
  }

  /// Get remaining backup codes count
  Future<int> getBackupCodesCount() async {
    final stored = await _secureStorage.read(key: _backupCodesKey);
    if (stored == null) return 0;
    final codes = jsonDecode(stored) as List;
    return codes.length;
  }

  /// Generate backup codes
  List<String> _generateBackupCodes() {
    final random = Random.secure();
    return List.generate(10, (i) {
      final part1 = random.nextInt(10000).toString().padLeft(4, '0');
      final part2 = random.nextInt(10000).toString().padLeft(4, '0');
      return '$part1-$part2';
    });
  }

  /// Generate TOTP code
  String _generateTOTP(String secret, [int? timeStep]) {
    final step = timeStep ?? _getTimeStep();
    final key = base32Decode(secret);

    // Convert step to 8 bytes
    final buffer = List<int>.filled(8, 0);
    var value = step;
    for (var i = 7; i >= 0; i--) {
      buffer[i] = value & 0xff;
      value >>= 8;
    }

    // HMAC-SHA1
    final hmac = Hmac(sha1, key);
    final digest = hmac.convert(buffer);

    // Dynamic truncation
    final offset = digest.bytes[digest.bytes.length - 1] & 0x0f;
    final binary =
        ((digest.bytes[offset] & 0x7f) << 24) |
        ((digest.bytes[offset + 1] & 0xff) << 16) |
        ((digest.bytes[offset + 2] & 0xff) << 8) |
        (digest.bytes[offset + 3] & 0xff);

    final otp = binary % pow(10, _digits);
    return otp.toString().padLeft(_digits, '0');
  }

  int _getTimeStep() {
    return DateTime.now().millisecondsSinceEpoch ~/ (1000 * _period);
  }

  /// Generate QR Code URL for authenticator apps
  Future<String> generateQRCodeURL(String email, String accountName) async {
    final secret = await getSecret() ?? await generateSecret();
    return 'otpauth://totp/$accountName:$email?secret=$secret&issuer=SmartAttendance&digits=$_digits&algorithm=$_algorithm&period=$_period';
  }

  /// Get setup info for manual entry
  Future<Map<String, String>> getSetupInfo() async {
    final secret = await getSecret() ?? await generateSecret();
    return {
      'secret': secret,
      'account': 'Smart Attendance',
      'algorithm': _algorithm,
      'digits': _digits.toString(),
      'period': _period.toString(),
    };
  }

  /// Clear all 2FA data (for logout)
  Future<void> clearData() async {
    await _secureStorage.delete(key: _secretKey);
    await _secureStorage.delete(key: _backupCodesKey);
    // Don't delete enabled status - needed for next login
  }
}

// Base32 encoding
const _base32Chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

String base32Encode(List<int> data) {
  final buffer = StringBuffer();
  var bits = 0;
  var value = 0;

  for (final byte in data) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      buffer.write(_base32Chars[(value >> bits) & 0x1f]);
    }
  }

  if (bits > 0) {
    buffer.write(_base32Chars[(value << (5 - bits)) & 0x1f]);
  }

  return buffer.toString();
}

List<int> base32Decode(String encoded) {
  final cleaned = encoded.toUpperCase().replaceAll('=', '');
  final result = <int>[];
  var bits = 0;
  var value = 0;

  for (final char in cleaned.codeUnits) {
    final index = _base32Chars.indexOf(String.fromCharCode(char));
    if (index == -1) continue;

    value = (value << 5) | index;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      result.add((value >> bits) & 0xff);
    }
  }

  return result;
}

// Global instance
final twoFactorService = TwoFactorService();
