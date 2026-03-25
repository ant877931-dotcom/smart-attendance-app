import 'package:flutter/foundation.dart';
import 'package:smart_attendance/core/services/error_handling_service.dart';

/// Safe Query Result
class SafeQueryResult {
  final bool isValid;
  final String? errorMessage;
  final String? query;
  final List<dynamic>? parameters;

  SafeQueryResult({
    required this.isValid,
    this.errorMessage,
    this.query,
    this.parameters,
  });

  /// Get user-friendly error message
  String getUserMessage() {
    if (isValid) return 'Query valid';

    switch (errorMessage) {
      case 'Role tidak valid atau tidak diizinkan':
        return 'Role pengguna tidak valid atau tidak memiliki izin';
      case 'Akses ke tabel tidak diizinkan untuk role Anda':
        return 'Anda tidak memiliki izin untuk mengakses tabel ini';
      case 'Query mengandung perintah berbahaya':
        return 'Query mengandung perintah yang tidak diizinkan';
      case 'Query mengandung karakter SQL injection':
        return 'Query mengandung karakter berbahaya yang dapat menyebabkan SQL injection';
      case 'Hanya query SELECT yang diizinkan':
        return 'Hanya query SELECT yang diperbolehkan untuk keamanan';
      default:
        return errorMessage ?? 'Terjadi kesalahan validasi query';
    }
  }
}

/// Safe Query Builder
class SafeQueryBuilder {
  static final SafeQueryBuilder _instance = SafeQueryBuilder._internal();
  factory SafeQueryBuilder() => _instance;
  SafeQueryBuilder._internal();

  final ErrorHandlingService _errorHandler = ErrorHandlingService();

  static const List<String> _dangerousPatterns = [
    'drop',
    'delete',
    'truncate',
    'alter',
    'create',
    'insert',
    'update',
    'grant',
    'revoke',
    'shutdown',
    'kill',
    'load_file',
    'into outfile',
    'into dumpfile',
    'union',
    'exec',
    'execute',
    'sp_',
    'xp_',
    '0x',
    '--',
    '/*',
    '*/',
    'char(',
    'concat(',
    'substring(',
    'replace(',
    'cast(',
    'convert(',
    'declare',
    'set @',
    '@@',
    'information_schema',
    'mysql.',
    'pg_',
    'sqlite_',
  ];

  static const Map<String, List<String>> _allowedTablesByRole = {
    'super_admin': [
      'attendance',
      'user_profiles',
      'activities',
      'groups',
      'teams',
      'sub_teams',
      'leave_requests',
      'audit_logs',
      'organizations',
    ],
    'admin': [
      'attendance',
      'user_profiles',
      'activities',
      'groups',
      'teams',
      'sub_teams',
    ],
    'division_head': ['attendance', 'user_profiles', 'activities'],
    'group_head': ['attendance', 'user_profiles', 'activities'],
    'team_lead': ['attendance', 'user_profiles'],
    'employee': ['attendance', 'user_profiles'],
  };

  SafeQueryResult buildSelectQuery({
    required String userRole,
    required String tableName,
    List<String>? columns,
    Map<String, dynamic>? whereConditions,
    List<String>? orderBy,
    int? limit,
    int? offset,
  }) {
    try {
      final tableValidation = _validateTableName(tableName);
      if (!tableValidation.isValid) return tableValidation;

      if (!_allowedTablesByRole.containsKey(userRole)) {
        return SafeQueryResult(
          isValid: false,
          errorMessage: 'Role tidak valid atau tidak diizinkan',
        );
      }

      final allowedTables = _allowedTablesByRole[userRole]!;
      if (!allowedTables.contains(tableName.toLowerCase())) {
        return SafeQueryResult(
          isValid: false,
          errorMessage:
              'Akses ke tabel $tableName tidak diizinkan untuk role Anda',
        );
      }

      final selectClause = _buildSelectClause(columns ?? ['*']);
      final fromClause = 'FROM $tableName';
      final whereClause = _buildWhereClause(whereConditions);
      final orderByClause = _buildOrderByClause(orderBy);
      final limitClause = _buildLimitClause(limit, offset);

      final queryParts = [selectClause, fromClause];
      if (whereClause.isNotEmpty) queryParts.add(whereClause);
      if (orderByClause.isNotEmpty) queryParts.add(orderByClause);
      if (limitClause.isNotEmpty) queryParts.add(limitClause);

      final query = queryParts.join(' ');
      final validation = _validateQuery(query);
      if (!validation.isValid) return validation;

      return SafeQueryResult(
        isValid: true,
        query: query,
        parameters: _extractParameters(whereConditions),
      );
    } catch (e) {
      debugPrint('Safe Query Builder Error: $e');
      _errorHandler.logError('SafeQueryBuilder.buildSelectQuery', e.toString());
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Gagal membangun query yang aman',
      );
    }
  }

  String _buildWhereClause(Map<String, dynamic>? conditions) {
    if (conditions == null || conditions.isEmpty) return '';
    final whereParts = <String>[];
    conditions.forEach((column, value) {
      final columnValidation = _validateColumnName(column);
      if (!columnValidation.isValid)
        throw Exception('Kolom tidak valid: $column');
      if (value is List) {
        whereParts.add('$column IN (${value.map((_) => '?').join(', ')})');
      } else if (value is Map) {
        value.forEach((operator, val) {
          whereParts.add('$column $operator ?');
        });
      } else {
        whereParts.add('$column = ?');
      }
    });
    return 'WHERE ${whereParts.join(' AND ')}';
  }

  String _buildSelectClause(List<String> columns) {
    return 'SELECT ${columns.join(', ')}';
  }

  String _buildOrderByClause(List<String>? orderBy) {
    if (orderBy == null || orderBy.isEmpty) return '';
    return 'ORDER BY ${orderBy.join(', ')}';
  }

  String _buildLimitClause(int? limit, int? offset) {
    if (limit == null && offset == null) return '';
    final limitValue = limit ?? 1000;
    final offsetValue = offset ?? 0;
    if (limitValue > 1000) throw Exception('Limit maksimum adalah 1000');
    if (offsetValue < 0) throw Exception('Offset tidak boleh negatif');
    return 'LIMIT $limitValue OFFSET $offsetValue';
  }

  SafeQueryResult _validateTableName(String tableName) {
    final cleanName = tableName.trim().toLowerCase();
    for (final pattern in _dangerousPatterns) {
      if (cleanName.contains(pattern))
        return SafeQueryResult(
          isValid: false,
          errorMessage: 'Nama tabel mengandung pola berbahaya',
        );
    }
    if (cleanName.contains(RegExp(r'[;"' + "'" + r'\\]')))
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Nama tabel mengandung karakter tidak valid',
      );
    if (cleanName.length > 64)
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Nama tabel terlalu panjang',
      );
    return SafeQueryResult(isValid: true, query: tableName);
  }

  SafeQueryResult _validateColumnName(String columnName) {
    final cleanName = columnName.trim().toLowerCase();
    for (final pattern in _dangerousPatterns) {
      if (cleanName.contains(pattern))
        return SafeQueryResult(
          isValid: false,
          errorMessage: 'Nama kolom mengandung pola berbahaya',
        );
    }
    if (cleanName.contains(RegExp(r'[;"' + "'" + r'\\]')))
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Nama kolom mengandung karakter tidak valid',
      );
    if (cleanName.length > 64)
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Nama kolom terlalu panjang',
      );
    return SafeQueryResult(isValid: true, query: columnName);
  }

  SafeQueryResult _validateQuery(String query) {
    final cleanQuery = query.toLowerCase();
    for (final pattern in _dangerousPatterns) {
      if (cleanQuery.contains(pattern))
        return SafeQueryResult(
          isValid: false,
          errorMessage: 'Query mengandung perintah berbahaya',
        );
    }
    if (cleanQuery.contains(RegExp(r'["' + "'" + r'][\s]*[;\\]')))
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Query mengandung karakter SQL injection',
      );
    if (query.length > 10000)
      return SafeQueryResult(
        isValid: false,
        errorMessage: 'Query terlalu panjang',
      );
    return SafeQueryResult(isValid: true, query: query);
  }

  List<dynamic> _extractParameters(Map<String, dynamic>? conditions) {
    if (conditions == null) return [];
    final parameters = <dynamic>[];
    conditions.forEach((column, value) {
      if (value is List) {
        parameters.addAll(value);
      } else if (value is Map) {
        value.forEach((operator, val) {
          parameters.add(val);
        });
      } else {
        parameters.add(value);
      }
    });
    return parameters;
  }

  SafeQueryResult validateCustomQuery(String query, String userRole) {
    try {
      final cleanQuery = query.toLowerCase().trim();
      for (final pattern in _dangerousPatterns) {
        if (cleanQuery.contains(pattern))
          return SafeQueryResult(
            isValid: false,
            errorMessage: 'Query mengandung perintah berbahaya',
          );
      }
      if (!cleanQuery.startsWith('select'))
        return SafeQueryResult(
          isValid: false,
          errorMessage: 'Hanya query SELECT yang diizinkan',
        );
      final tablePattern = RegExp(r'from\s+(\w+)', caseSensitive: false);
      final match = tablePattern.firstMatch(cleanQuery);
      if (match != null) {
        final tableName = match.group(1);
        final allowedTables = _allowedTablesByRole[userRole] ?? [];
        if (tableName != null &&
            !allowedTables.contains(tableName.toLowerCase())) {
          return SafeQueryResult(
            isValid: false,
            errorMessage: 'Akses ke tabel $tableName tidak diizinkan',
          );
        }
      }
      return SafeQueryResult(isValid: true, query: query);
    } catch (e) {
      return SafeQueryResult(isValid: false, errorMessage: 'Query tidak valid');
    }
  }
}

final safeQueryBuilder = SafeQueryBuilder();
