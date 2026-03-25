import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BiometricService', () {
    late BiometricService biometricService;
    // Use a map to simulate secure storage state
    final Map<String, String> mockStorage = {};

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      biometricService = BiometricService();
      mockStorage.clear(); // Clear storage before each test

      // Mock Local Auth Channel
      const MethodChannel channel = MethodChannel(
        'plugins.flutter.io/local_auth',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
            if (methodCall.method == 'getAvailableBiometrics') {
              return <String>['fingerprint'];
            } else if (methodCall.method == 'authenticate') {
              return true;
            } else if (methodCall.method == 'isDeviceSupported') {
              return true;
            }
            return null;
          });

      // Mock Flutter Secure Storage Channel
      const MethodChannel secureStorageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'write') {
              final key = methodCall.arguments['key'] as String;
              final value = methodCall.arguments['value'] as String;
              mockStorage[key] = value;
              return null;
            } else if (methodCall.method == 'read') {
              final key = methodCall.arguments['key'] as String;
              return mockStorage[key];
            } else if (methodCall.method == 'deleteAll') {
              mockStorage.clear();
              return null;
            } else if (methodCall.method == 'delete') {
              final key = methodCall.arguments['key'] as String;
              mockStorage.remove(key);
              return null;
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/local_auth'),
            null,
          );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            null,
          );
    });

    test('isBiometricAvailable returns bool', () async {
      final result = await biometricService.isBiometricAvailable();
      expect(result, true);
    });

    test('authenticate returns result', () async {
      final result = await biometricService.authenticate();
      expect(result, true);
    });

    test('saveCredentials stores data', () async {
      await biometricService.saveCredentials('test@email.com', 'password');
      final creds = await biometricService.getCredentials();
      expect(creds, isNotNull);
      expect(creds!['email'], 'test@email.com');
      expect(creds['password'], 'password');
    });

    test('clearCredentials removes data', () async {
      await biometricService.saveCredentials('test@email.com', 'password');
      await biometricService.clearCredentials();
      final creds = await biometricService.getCredentials();
      expect(creds, isNull);
    });
  });
}
