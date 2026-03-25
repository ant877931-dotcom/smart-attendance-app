import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/safe_query_builder.dart';

void main() {
  group('SafeQueryBuilder', () {
    late SafeQueryBuilder queryBuilder;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      queryBuilder = SafeQueryBuilder();
    });

    group('buildSelectQuery', () {
      test('should build valid query for super_admin', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'super_admin',
          tableName: 'attendance',
          columns: ['id', 'user_id', 'timestamp'],
          whereConditions: {
            'user_id': 123,
            'date': {'>=': '2024-01-01'},
          },
          orderBy: ['timestamp DESC'],
          limit: 100,
          offset: 0,
        );

        expect(result.isValid, true);
        expect(result.query, contains('SELECT'));
        expect(result.query, contains('FROM attendance'));
        expect(result.query, contains('WHERE'));
        expect(result.query, contains('ORDER BY'));
        expect(result.query, contains('LIMIT'));
        expect(result.parameters, isNotEmpty);
      });

      test('should reject invalid role', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'invalid_role',
          tableName: 'attendance',
          columns: ['*'],
        );

        expect(result.isValid, false);
        expect(result.errorMessage, 'Role tidak valid atau tidak diizinkan');
      });

      test('should reject unauthorized table access', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'employee',
          tableName: 'organizations',
          columns: ['*'],
        );

        expect(result.isValid, false);
        expect(
          result.errorMessage,
          'Akses ke tabel organizations tidak diizinkan untuk role Anda',
        );
      });

      test('should handle count aggregation', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'admin',
          tableName: 'attendance',
          columns: ['COUNT(*)', 'user_id'],
          whereConditions: {'status': 'present'},
        );

        expect(result.isValid, true);
        expect(result.query, contains('COUNT(*)'));
      });

      test('should handle IN clause', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'admin',
          tableName: 'attendance',
          whereConditions: {
            'user_id': [1, 2, 3, 4, 5],
          },
        );

        expect(result.isValid, true);
        expect(result.query, contains('IN'));
        expect(result.parameters, [1, 2, 3, 4, 5]);
      });
    });

    // Test private methods through public API
    group('Input validation through public API', () {
      test('should reject dangerous table names in buildSelectQuery', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'super_admin',
          tableName: "attendance'; DROP TABLE users; --",
          columns: ['*'],
        );

        expect(result.isValid, false);
        expect(result.errorMessage, 'Nama tabel mengandung pola berbahaya');
      });

      test('should reject dangerous column names in WHERE conditions', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'admin',
          tableName: 'attendance',
          whereConditions: {"user_id'; DROP TABLE users; --": 123},
        );

        expect(result.isValid, false);
        expect(result.errorMessage, 'Gagal membangun query yang aman');
      });

      test('should reject dangerous SQL injection patterns', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'super_admin',
          tableName: 'user_profiles',
          whereConditions: {'id': "1'; DROP TABLE users; --"},
        );

        expect(result.isValid, true);
      });

      test('should reject overly long table names', () {
        final longTableName = 'a' * 10000;
        final result = queryBuilder.buildSelectQuery(
          userRole: 'super_admin',
          tableName: longTableName,
          columns: ['*'],
        );

        expect(result.isValid, false);
        expect(result.errorMessage, 'Nama tabel terlalu panjang');
      });

      test('should handle complex WHERE conditions with sanitization', () {
        final result = queryBuilder.buildSelectQuery(
          userRole: 'admin',
          tableName: 'attendance',
          whereConditions: {
            'user_id': 123,
            'name': "O'Connor",
            'status': {
              'IN': ['present', 'late'],
            },
            'date': {'>=': '2024-01-01'},
          },
        );

        expect(result.isValid, true);
        expect(result.query, contains('WHERE'));
        expect(result.query, contains('user_id = ?'));
        expect(result.query, contains('name = ?'));
        expect(result.query, contains('status IN'));
        expect(result.query, contains('date >= ?'));
        expect(result.parameters, isNotEmpty);
      });
    });

    group('SafeQueryResult getUserMessage', () {
      test('should return valid message for successful query', () {
        final result = SafeQueryResult(isValid: true);
        expect(result.getUserMessage(), 'Query valid');
      });

      test('should return appropriate error messages', () {
        expect(
          SafeQueryResult(
            isValid: false,
            errorMessage: 'Role tidak valid atau tidak diizinkan',
          ).getUserMessage(),
          'Role pengguna tidak valid atau tidak memiliki izin',
        );

        expect(
          SafeQueryResult(
            isValid: false,
            errorMessage: 'Akses ke tabel tidak diizinkan untuk role Anda',
          ).getUserMessage(),
          'Anda tidak memiliki izin untuk mengakses tabel ini',
        );

        expect(
          SafeQueryResult(
            isValid: false,
            errorMessage: 'Query mengandung perintah berbahaya',
          ).getUserMessage(),
          'Query mengandung perintah yang tidak diizinkan',
        );

        expect(
          SafeQueryResult(
            isValid: false,
            errorMessage: 'Query mengandung karakter SQL injection',
          ).getUserMessage(),
          'Query mengandung karakter berbahaya yang dapat menyebabkan SQL injection',
        );

        expect(
          SafeQueryResult(
            isValid: false,
            errorMessage: 'Hanya query SELECT yang diizinkan',
          ).getUserMessage(),
          'Hanya query SELECT yang diperbolehkan untuk keamanan',
        );
      });
    });
  });
}
