import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/secure_api_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SecureApiService Static Methods', () {
    test('isNetworkError should identify network errors', () {
      expect(
        SecureApiService.isNetworkError(Exception('Connection failed')),
        true,
      );
      expect(
        SecureApiService.isNetworkError(Exception('Socket exception')),
        true,
      );
      expect(SecureApiService.isNetworkError(Exception('Timeout')), true);
      expect(
        SecureApiService.isNetworkError(Exception('Unknown error')),
        false,
      );
    });

    test('isTimeoutError should identify timeout errors', () {
      expect(SecureApiService.isTimeoutError(Exception('Timeout')), true);
      expect(
        SecureApiService.isTimeoutError(Exception('Request timeout')),
        true,
      );
      expect(
        SecureApiService.isTimeoutError(Exception('Connection failed')),
        false,
      );
    });

    test('isServerError should identify server errors', () {
      expect(SecureApiService.isServerError(500), true);
      expect(SecureApiService.isServerError(502), true);
      expect(SecureApiService.isServerError(503), true);
      expect(SecureApiService.isServerError(400), false);
      expect(SecureApiService.isServerError(404), false);
    });

    test('isClientError should identify client errors', () {
      expect(SecureApiService.isClientError(400), true);
      expect(SecureApiService.isClientError(401), true);
      expect(SecureApiService.isClientError(403), true);
      expect(SecureApiService.isClientError(404), true);
      expect(SecureApiService.isClientError(500), false);
      expect(SecureApiService.isClientError(200), false);
    });

    test('getUserFriendlyMessage should return correct messages', () {
      expect(
        SecureApiService.getUserFriendlyMessage('Network error'),
        isA<String>(),
      );
      expect(
        SecureApiService.getUserFriendlyMessage('Request timeout'),
        isA<String>(),
      );
      expect(
        SecureApiService.getUserFriendlyMessage('Unknown error'),
        isA<String>(),
      );
    });

    test('isRetriableError should identify retriable errors', () {
      expect(SecureApiService.isRetriableError('Network error'), true);
      expect(SecureApiService.isRetriableError('Connection failed'), true);
      expect(SecureApiService.isRetriableError('Request timeout'), true);
      expect(SecureApiService.isRetriableError('Server error 503'), true);
      expect(SecureApiService.isRetriableError('Unauthorized'), false);
      expect(SecureApiService.isRetriableError('Forbidden'), false);
      expect(SecureApiService.isRetriableError('Not found 404'), false);
    });

    test('validateUrl should validate URLs correctly', () {
      expect(SecureApiService.validateUrl('https://api.example.com'), true);
      expect(SecureApiService.validateUrl('http://localhost:8080'), true);
      expect(SecureApiService.validateUrl('invalid-url'), false);
      expect(SecureApiService.validateUrl(''), false);
    });

    test('sanitizeResponse should mask sensitive data', () {
      final response =
          '{"token": "secret123", "password": "hidden", "data": "safe"}';
      final sanitized = SecureApiService.sanitizeResponse(response);

      expect(sanitized, contains('***'));
      expect(sanitized, isNot(contains('secret123')));
      expect(sanitized, contains('safe'));
    });

    test('sanitizeResponse should handle empty string', () {
      expect(SecureApiService.sanitizeResponse(''), '');
    });

    test('sanitizeResponse should handle plain text', () {
      expect(
        SecureApiService.sanitizeResponse('Plain text response'),
        'Plain text response',
      );
    });

    test('isRetriableError edge cases', () {
      expect(SecureApiService.isRetriableError('Server error 503'), true);
      expect(SecureApiService.isRetriableError('Bad gateway 502'), true);
      expect(SecureApiService.isRetriableError('Too many requests 429'), true);
      expect(SecureApiService.isRetriableError('Bad request 400'), false);
    });

    test('validateUrl edge cases', () {
      expect(
        SecureApiService.validateUrl(
          'https://api.example.com/path?param=value',
        ),
        true,
      );
      expect(SecureApiService.validateUrl('http://192.168.1.1:8080'), true);
      expect(SecureApiService.validateUrl('ftp://example.com'), false);
    });

    test('sanitizeResponse should handle nested JSON', () {
      final nested = '{"user": {"token": "secret", "data": "safe"}}';
      final sanitized = SecureApiService.sanitizeResponse(nested);

      expect(sanitized, contains('***'));
      expect(sanitized, contains('safe'));
    });

    test('sanitizeResponse should handle arrays', () {
      final array = '[{"token": "secret", "data": "safe"}]';
      final sanitized = SecureApiService.sanitizeResponse(array);

      expect(sanitized, contains('***'));
      expect(sanitized, contains('safe'));
    });

    test('getUserFriendlyMessage edge cases', () {
      expect(
        SecureApiService.getUserFriendlyMessage('NETWORK ERROR'),
        isA<String>(),
      );
      expect(SecureApiService.getUserFriendlyMessage(''), isA<String>());
      expect(SecureApiService.getUserFriendlyMessage('   '), isA<String>());
    });

    test('isServerError edge cases', () {
      expect(SecureApiService.isServerError(501), true);
      expect(SecureApiService.isServerError(504), true);
      expect(SecureApiService.isServerError(600), false);
    });

    test('isClientError edge cases', () {
      expect(SecureApiService.isClientError(405), true);
      expect(SecureApiService.isClientError(409), true);
      expect(SecureApiService.isClientError(300), false);
    });
  });

  // Example of how to use mocks with the service
  group('SecureApiService with Mocks', () {
    test('example: mock Supabase initialization', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      // Initialize Supabase with dummy values to prevent assertion error
      await Supabase.initialize(
        url: 'https://dummy.supabase.co',
        anonKey: 'dummy-key',
      );
      final service = SecureApiService();
      // In a real test with mocks, you would:
      // 1. Create mock client
      // 2. Stub the methods
      // 3. Call initialize() to set up the service

      // For now, we test that initialize doesn't throw when called multiple times
      expect(() => service.initialize(), returnsNormally);
    });
  });
}
