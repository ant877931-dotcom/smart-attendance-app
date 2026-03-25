import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/error_handling_service.dart';

void main() {
  group('ErrorHandlingService', () {
    late ErrorHandlingService errorService;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      errorService = ErrorHandlingService();
      errorService.clearErrorLogs();
    });

    group('executeWithRetry', () {
      test('should succeed on first attempt', () async {
        int attemptCount = 0;

        final result = await errorService.executeWithRetry(
          operation: () async {
            attemptCount++;
            return 'success';
          },
          operationName: 'Test Operation',
          showDebugLog: false,
        );

        expect(result, 'success');
        expect(attemptCount, 1);
      });

      test('should retry on failure and eventually succeed', () async {
        int attemptCount = 0;

        final result = await errorService.executeWithRetry(
          operation: () async {
            attemptCount++;
            if (attemptCount < 3) {
              throw Exception('Temporary failure');
            }
            return 'success';
          },
          operationName: 'Retry Test',
          maxRetries: 3,
          showDebugLog: false,
        );

        expect(result, 'success');
        expect(attemptCount, 3);
      });

      test('should fail after max retries', () async {
        int attemptCount = 0;

        await expectLater(
          errorService.executeWithRetry(
            operation: () async {
              attemptCount++;
              throw Exception('Persistent failure');
            },
            operationName: 'Fail Test',
            maxRetries: 1,
            showDebugLog: false,
          ),
          throwsException,
        );

        expect(attemptCount, 1);
      });
    });

    group('executeWithFallback', () {
      test('should use primary operation when successful', () async {
        final result = await errorService.executeWithFallback(
          primaryOperation: () async => 'primary success',
          fallbackOperation: () async => 'fallback success',
          operationName: 'Primary Success Test',
          showDebugLog: false,
        );

        expect(result, 'primary success');
      });

      test('should use fallback when primary fails', () async {
        final result = await errorService.executeWithFallback(
          primaryOperation: () async {
            throw Exception('Primary failed');
          },
          fallbackOperation: () async => 'fallback success',
          operationName: 'Fallback Test',
          showDebugLog: false,
        );

        expect(result, 'fallback success');
      });

      test('should return null when both primary and fallback fail', () async {
        final result = await errorService.executeWithFallback(
          primaryOperation: () async {
            throw Exception('Primary failed');
          },
          fallbackOperation: () async {
            throw Exception('Fallback failed');
          },
          operationName: 'Both Fail Test',
          showDebugLog: false,
        );

        expect(result, isNull);
      });
    });

    group('logError', () {
      test('should log error with correct details', () {
        errorService.logError('Test Operation', 'Test error message', 1);

        final logs = errorService.getErrorLogs();
        expect(logs.length, 1);

        final log = logs.first;
        expect(log.operation, 'Test Operation');
        expect(log.error, 'Test error message');
        expect(log.attempt, 1);
        expect(log.timestamp, isA<DateTime>());
      });

      test('should maintain log order (newest first)', () {
        errorService.logError('Op1', 'Error1', 1);
        errorService.logError('Op2', 'Error2', 1);
        errorService.logError('Op3', 'Error3', 1);

        final logs = errorService.getErrorLogs();
        expect(logs.length, 3);
        expect(logs[0].operation, 'Op3');
        expect(logs[1].operation, 'Op2');
        expect(logs[2].operation, 'Op1');
      });

      test('should limit log size', () {
        for (int i = 0; i < 150; i++) {
          errorService.logError('Test Operation', 'Test error', 1);
        }

        final logs = errorService.getErrorLogs();
        expect(logs.length, 100);
      });
    });

    group('getErrorLogs', () {
      test('should return unmodifiable list', () {
        errorService.logError('Test', 'Error', 1);

        final logs = errorService.getErrorLogs();
        expect(
          () => logs.add(
            ErrorLog(
              timestamp: DateTime.now(),
              operation: 'Test',
              error: 'Error',
              attempt: 1,
            ),
          ),
          throwsUnsupportedError,
        );
      });
    });

    group('clearErrorLogs', () {
      test('should clear all logs', () {
        errorService.logError('Test1', 'Error1', 1);
        errorService.logError('Test2', 'Error2', 1);

        expect(errorService.getErrorLogs().length, 2);

        errorService.clearErrorLogs();

        expect(errorService.getErrorLogs().length, 0);
      });
    });

    group('getErrorsByOperation', () {
      test('should return errors for specific operation', () {
        errorService.logError('Operation1', 'Error1', 1);
        errorService.logError('Operation2', 'Error2', 1);
        errorService.logError('Operation1', 'Error3', 1);

        final operation1Errors = errorService.getErrorsByOperation(
          'Operation1',
        );
        expect(operation1Errors.length, 2);
      });

      test('should return empty list for non-existent operation', () {
        final errors = errorService.getErrorsByOperation('NonExistent');
        expect(errors.length, 0);
      });
    });

    group('getErrorStats', () {
      test('should return error statistics', () {
        errorService.logError('Op1', 'Error1', 1);
        errorService.logError('Op1', 'Error1', 1);
        errorService.logError('Op2', 'Error2', 1);

        final stats = errorService.getErrorStats();
        expect(stats.length, 2);
      });

      test('should return empty map when no errors', () {
        final stats = errorService.getErrorStats();
        expect(stats.length, 0);
      });
    });

    group('getUserFriendlyMessage', () {
      test('should return network error message', () {
        final message = errorService.getUserFriendlyMessage('Network error');
        expect(message, isA<String>());
      });

      test('should return timeout error message', () {
        final message = errorService.getUserFriendlyMessage('Request timeout');
        expect(message, isA<String>());
      });

      test('should return default error message', () {
        final message = errorService.getUserFriendlyMessage('Unknown error');
        expect(message, isA<String>());
      });
    });

    group('isRetriableError', () {
      test('should identify network errors as retriable', () {
        expect(errorService.isRetriableError('Network error'), true);
        expect(errorService.isRetriableError('Connection failed'), true);
      });

      test('should identify timeout errors as retriable', () {
        expect(errorService.isRetriableError('Request timeout'), true);
      });

      test('should not identify auth errors as retriable', () {
        expect(errorService.isRetriableError('Unauthorized'), false);
        expect(errorService.isRetriableError('Forbidden'), false);
      });
    });

    group('ErrorLog', () {
      test('should create error log with correct properties', () {
        final timestamp = DateTime.now();
        final log = ErrorLog(
          timestamp: timestamp,
          operation: 'Test Operation',
          error: 'Test Error',
          attempt: 1,
        );

        expect(log.timestamp, timestamp);
        expect(log.operation, 'Test Operation');
        expect(log.error, 'Test Error');
        expect(log.attempt, 1);
      });

      test('should convert to JSON', () {
        final timestamp = DateTime.now();
        final log = ErrorLog(
          timestamp: timestamp,
          operation: 'Test Operation',
          error: 'Test Error',
          attempt: 1,
        );

        final json = log.toJson();
        expect(json['timestamp'], timestamp.toIso8601String());
        expect(json['operation'], 'Test Operation');
        expect(json['error'], 'Test Error');
        expect(json['attempt'], 1);
      });
    });

    group('Result', () {
      test('should create success result', () {
        final result = Result.success('test data');

        expect(result.isSuccess, true);
        expect(result.data, 'test data');
        expect(result.error, isNull);
      });

      test('should create failure result', () {
        final result = Result.failure('test error');

        expect(result.isSuccess, false);
        expect(result.data, isNull);
        expect(result.error, 'test error');
      });

      test('should execute operation and wrap result', () async {
        final result = await Result.execute(
          operation: () async => 'success data',
          operationName: 'Test Operation',
        );

        expect(result.isSuccess, true);
        expect(result.data, 'success data');
      });

      test('should handle operation failure', () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Operation failed');
          },
          operationName: 'Test Operation',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Operation failed'));
      });

      test('should getOrElse returns data when success', () {
        final result = Result.success('test data');
        final value = result.getOrElse('default');

        expect(value, 'test data');
      });

      test('should getOrElse returns default when failure', () {
        final result = Result.failure('error');
        final value = result.getOrElse('default');

        expect(value, 'default');
      });

      test('should getOrNull returns data when success', () {
        final result = Result.success('test data');
        final value = result.getOrNull();

        expect(value, 'test data');
      });

      test('should getOrNull returns null when failure', () {
        final result = Result.failure('error');
        final value = result.getOrNull();

        expect(value, isNull);
      });
    });
  });
}
