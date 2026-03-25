import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/utils/result.dart';

void main() {
  group('Result', () {
    test('should create success result', () {
      final result = Result.success('test data');

      expect(result.isSuccess, true);
      expect(result.data, 'test data');
      expect(result.error, isNull);
    });

    test('should create failure result', () {
      final result = Result.failureMsg('test error');

      expect(result.isSuccess, false);
      expect(() => result.data, throwsA(isA<Exception>()));
      expect(result.error, 'test error');
    });

    test('should map result to another type', () {
      final result = Result.success('hello');
      final mapped = result.map((data) => data.toUpperCase());

      expect(mapped.isSuccess, true);
      expect(mapped.data, 'HELLO');
    });

    test('should handle null data in success result', () {
      final result = Result.success(null);

      expect(result.isSuccess, true);
      expect(result.data, isNull);
      expect(result.error, isNull);
    });

    test('should handle empty string data', () {
      final result = Result.success('');

      expect(result.isSuccess, true);
      expect(result.data, '');
    });

    test('should handle complex data types', () {
      final complexData = {'key': 'value', 'number': 42};
      final result = Result.success(complexData);

      expect(result.isSuccess, true);
      expect(result.data, complexData);
    });

    test('should handle multiple error types', () {
      final stringError = Result.fail('string error');
      final intError = Result.fail(500);
      final mapError = Result.fail({'error': 'map error'});

      expect(stringError.error, 'string error');
      expect(intError.error, '500');
      expect(mapError.error, "{error: map error}");
    });

    test('should chain operations with map', () {
      final result = Result.success(
        5,
      ).map((data) => data * 2).map((data) => data.toString());

      expect(result.isSuccess, true);
      expect(result.data, '10');
    });

    test('should handle map on failure result', () {
      final result = Result.fail(
        'original error',
      ).map((data) => data.toUpperCase());

      expect(result.isSuccess, false);
      expect(result.error, 'original error');
    });

    test('should handle deeply nested map operations', () {
      final result = Result.success(1)
          .map((data) => data + 1)
          .map((data) => data * 2)
          .map((data) => data.toString())
          .map((data) => data.length);

      expect(result.isSuccess, true);
      expect(result.data, 1);
    });

    test('should handle map operations that return null', () {
      final result = Result.success('test').map((data) => null);

      expect(result.isSuccess, true);
      expect(result.data, isNull);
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

    test('should handle async operations', () async {
      final result = await Result.execute(
        operation: () async {
          await Future.delayed(Duration(milliseconds: 100));
          return 'async data';
        },
        operationName: 'Async Test',
      );

      expect(result.isSuccess, true);
      expect(result.data, 'async data');
    });

    test('should handle nested async operations', () async {
      final result = await Result.execute(
        operation: () async {
          final innerResult = await Result.execute(
            operation: () async => 'inner data',
            operationName: 'Inner Operation',
          );

          if (innerResult.isSuccess) {
            return 'outer data: ${innerResult.data}';
          } else {
            throw Exception(innerResult.error);
          }
        },
        operationName: 'Nested Operation',
      );

      expect(result.isSuccess, true);
      expect(result.data, 'outer data: inner data');
    });

    test('should handle exception with stack trace', () async {
      final result = await Result.execute(
        operation: () async {
          throw Exception('Detailed error message');
        },
        operationName: 'Error Operation',
      );

      expect(result.isSuccess, false);
      expect(result.error, contains('Detailed error message'));
    });

    test('should handle operation name in error message', () async {
      final result = await Result.execute(
        operation: () async {
          throw Exception('Specific error');
        },
        operationName: 'Named Operation',
      );

      expect(result.isSuccess, false);
      expect(result.error, contains('Named Operation'));
      expect(result.error, contains('Specific error'));
    });

    test(
      'should handle operation name in error message with complex error',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Complex error details');
          },
          operationName: 'Complex Operation',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Complex Operation'));
        expect(result.error, contains('Complex error details'));
      },
    );

    test(
      'should handle operation name in error message with special characters',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Special error');
          },
          operationName: 'Special Operation @#\$%',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Special Operation @#\$%'));
        expect(result.error, contains('Special error'));
      },
    );

    test(
      'should handle operation name in error message with very long name',
      () async {
        final longName = 'A' * 1000;
        final result = await Result.execute(
          operation: () async {
            throw Exception('Long name error');
          },
          operationName: longName,
        );

        expect(result.isSuccess, false);
        expect(result.error, contains(longName));
        expect(result.error, contains('Long name error'));
      },
    );

    test(
      'should handle operation name in error message with unicode characters',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Unicode error');
          },
          operationName: 'Unicode Operation 🚀🌟',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Unicode Operation 🚀🌟'));
        expect(result.error, contains('Unicode error'));
      },
    );

    test(
      'should handle operation name in error message with newlines',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Newline error');
          },
          operationName: 'Newline\nOperation',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Newline\nOperation'));
        expect(result.error, contains('Newline error'));
      },
    );

    test('should handle operation name in error message with tabs', () async {
      final result = await Result.execute(
        operation: () async {
          throw Exception('Tab error');
        },
        operationName: 'Tab\tOperation',
      );

      expect(result.isSuccess, false);
      expect(result.error, contains('Tab\tOperation'));
      expect(result.error, contains('Tab error'));
    });

    test(
      'should handle operation name in error message with multiple lines',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Multi-line error');
          },
          operationName: '''Multi-line
Operation
With
Multiple
Lines''',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Multi-line'));
        expect(result.error, contains('Multi-line error'));
      },
    );

    test(
      'should handle operation name in error message with empty lines',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Empty line error');
          },
          operationName: '''

Empty Line Operation

''',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Empty Line Operation'));
        expect(result.error, contains('Empty line error'));
      },
    );

    test(
      'should handle operation name in error message with mixed whitespace',
      () async {
        final result = await Result.execute(
          operation: () async {
            throw Exception('Mixed whitespace error');
          },
          operationName: '  \t\n  Mixed Whitespace Operation  \t\n  ',
        );

        expect(result.isSuccess, false);
        expect(result.error, contains('Mixed Whitespace Operation'));
        expect(result.error, contains('Mixed whitespace error'));
      },
    );

    test('should handle rapid successive operations', () async {
      final results = <Result<String>>[];

      for (int i = 0; i < 10; i++) {
        final result = await Result.execute(
          operation: () async => 'data $i',
          operationName: 'Operation $i',
        );
        results.add(result);
      }

      expect(results.length, 10);
      for (int i = 0; i < 10; i++) {
        expect(results[i].isSuccess, true);
        expect(results[i].data, 'data $i');
      }
    });

    test('should handle concurrent operations', () async {
      final futures = <Future<Result<String>>>[];

      for (int i = 0; i < 5; i++) {
        futures.add(
          Result.execute(
            operation: () async {
              await Future.delayed(Duration(milliseconds: i * 10));
              return 'concurrent data $i';
            },
            operationName: 'Concurrent Operation $i',
          ),
        );
      }

      final results = await Future.wait(futures);

      expect(results.length, 5);
      for (int i = 0; i < 5; i++) {
        expect(results[i].isSuccess, true);
        expect(results[i].data, 'concurrent data $i');
      }
    });

    test('should handle memory-intensive operations', () async {
      final largeData = List<int>.generate(10000, (i) => i);

      final result = await Result.execute(
        operation: () async => largeData,
        operationName: 'Memory Operation',
      );

      expect(result.isSuccess, true);
      expect(result.data, largeData);
    });
  });
}
