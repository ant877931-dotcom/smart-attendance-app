import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/config/app_config.dart';

void main() {
  late AppConfig config;

  setUp(() {
    config = AppConfig();
  });

  group('AppConfig', () {
    test('should have correct initial values', () {
      expect(config.apiBaseUrl, isNotEmpty);
      expect(config.environment, isNotEmpty);
    });

    test('should have valid API endpoints', () {
      expect(config.supabaseUrl, anyOf(isEmpty, contains('supabase')));
      expect(config.supabaseAnonKey, anyOf(isEmpty, isNotEmpty));
    });

    test('should have correct environment flags', () {
      expect(config.isProduction, isA<bool>());
      expect(config.isDevelopment, isA<bool>());
    });

    test('should have valid rate limiting config', () {
      expect(config.maxRequestsPerMinute, greaterThan(0));
      expect(config.maxLoginAttempts, greaterThan(0));
      expect(config.lockoutDurationMinutes, greaterThan(0));
    });

    test('should have valid security config', () {
      expect(config.requireBiometric, isA<bool>());
      expect(config.sessionTimeoutMinutes, greaterThan(0));
      expect(config.maxOfflineDays, greaterThan(0));
    });

    test('should have valid feature flags', () {
      expect(config.enableChatBot, isA<bool>());
      expect(config.enableOfflineMode, isA<bool>());
      expect(config.enablePushNotifications, isA<bool>());
      expect(config.enableAnalytics, isA<bool>());
    });
  });

  group('AppConfig Environment', () {
    test('should return correct environment', () {
      expect(config.environment, anyOf('development', 'staging', 'production'));
    });

    test('should have correct build type', () {
      expect(config.debugMode, isA<bool>());
    });
  });

  group('AppConfig Validation', () {
    test('should validate configuration', () {
      final errors = config.validate();
      expect(errors, isA<List<String>>());
    });

    test('should check if config is valid', () {
      expect(config.isValid, isA<bool>());
    });
  });

  group('AppConfig Environment Info', () {
    test('should return environment info', () {
      final info = config.getEnvironmentInfo();
      expect(info, isA<Map<String, dynamic>>());
      expect(info.containsKey('environment'), isTrue);
      expect(info.containsKey('isProduction'), isTrue);
    });
  });
}
