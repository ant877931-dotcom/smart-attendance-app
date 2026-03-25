import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

/// ============================================================
/// Performance Metrics Service
///
/// Features:
/// - Employee performance scoring
/// - Attendance analytics
/// - Productivity metrics
/// - Team performance comparison
/// - Period reports
/// ============================================================
class PerformanceMetricsService {
  static final PerformanceMetricsService _instance =
      PerformanceMetricsService._internal();
  factory PerformanceMetricsService() => _instance;
  PerformanceMetricsService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  /// Calculate employee performance score
  Future<PerformanceScore?> calculateEmployeeScore({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Get attendance data
      final attendance = await _getAttendanceData(userId, startDate, endDate);
      if (attendance == null) return null;

      // Calculate metrics
      final int totalDays = endDate.difference(startDate).inDays + 1;
      final int presentDays = attendance['present'] ?? 0;
      final int lateDays = attendance['late'] ?? 0;
      final int absentDays = totalDays - presentDays - lateDays;

      // Calculate scores (0-100)
      final double attendanceScore = (presentDays / totalDays) * 100;
      final double punctualityScore =
          ((presentDays - lateDays) / (presentDays + lateDays)) * 100;
      final double reliabilityScore =
          ((presentDays + lateDays) / totalDays) * 100;

      // Weighted final score
      final double finalScore =
          (attendanceScore * 0.4) +
          (punctualityScore * 0.3) +
          (reliabilityScore * 0.3);

      // Determine rating
      final String rating = _getRating(finalScore);

      return PerformanceScore(
        userId: userId,
        period:
            '${DateFormat('yyyy-MM-dd').format(startDate)} - ${DateFormat('yyyy-MM-dd').format(endDate)}',
        totalDays: totalDays,
        presentDays: presentDays,
        lateDays: lateDays,
        absentDays: absentDays,
        attendanceScore: attendanceScore,
        punctualityScore: punctualityScore,
        reliabilityScore: reliabilityScore,
        finalScore: finalScore,
        rating: rating,
        calculatedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint("Error calculating performance score: $e");
      return null;
    }
  }

  /// Get attendance data for a period
  Future<Map<String, int>?> _getAttendanceData(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final response = await _supabase
          .from('attendance')
          .select('status')
          .eq('user_id', userId)
          .gte('check_in_time', startDate.toIso8601String())
          .lte('check_in_time', endDate.toIso8601String());

      final List<dynamic> records = response;
      int present = 0;
      int late = 0;

      for (final record in records) {
        final status = record['status']?.toString().toLowerCase();
        if (status == 'present') {
          present++;
        } else if (status == 'late') {
          late++;
        }
      }

      return {'present': present, 'late': late};
    } catch (e) {
      debugPrint("Error getting attendance data: $e");
      return null;
    }
  }

  /// Get rating based on score
  String _getRating(double score) {
    if (score >= 90) return 'Excellent';
    if (score >= 80) return 'Very Good';
    if (score >= 70) return 'Good';
    if (score >= 60) return 'Fair';
    return 'Needs Improvement';
  }

  /// Get team performance comparison
  Future<List<TeamMemberScore>> getTeamPerformanceComparison({
    required String teamId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Get all team members
      final members = await _supabase
          .from('user_profiles')
          .select('id, full_name')
          .eq('team_id', teamId);

      List<TeamMemberScore> scores = [];

      for (final member in members) {
        final score = await calculateEmployeeScore(
          userId: member['id'],
          startDate: startDate,
          endDate: endDate,
        );

        if (score != null) {
          scores.add(
            TeamMemberScore(
              userId: member['id'],
              userName: member['full_name'],
              score: score.finalScore,
              rating: score.rating,
            ),
          );
        }
      }

      // Sort by score descending
      scores.sort((a, b) => b.score.compareTo(a.score));
      return scores;
    } catch (e) {
      debugPrint("Error getting team performance: $e");
      return [];
    }
  }

  /// Get attendance heatmap data
  Future<List<HeatmapData>> getAttendanceHeatmap({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final response = await _supabase
          .from('attendance')
          .select('check_in_time, status')
          .eq('user_id', userId)
          .gte('check_in_time', startDate.toIso8601String())
          .lte('check_in_time', endDate.toIso8601String())
          .order('check_in_time');

      Map<String, int> dayAttendance = {};
      final List<dynamic> records = response;

      for (final record in records) {
        final date = DateTime.parse(record['check_in_time']);
        final dayKey = DateFormat('yyyy-MM-dd').format(date);

        if (dayAttendance.containsKey(dayKey)) {
          dayAttendance[dayKey] = dayAttendance[dayKey]! + 1;
        } else {
          dayAttendance[dayKey] = 1;
        }
      }

      return dayAttendance.entries
          .map((e) => HeatmapData(date: DateTime.parse(e.key), value: e.value))
          .toList();
    } catch (e) {
      debugPrint("Error getting heatmap: $e");
      return [];
    }
  }

  /// Get monthly attendance summary
  Future<MonthlySummary> getMonthlySummary({
    required String groupId,
    required int year,
    required int month,
  }) async {
    try {
      final startDate = DateTime(year, month, 1);
      final endDate = DateTime(year, month + 1, 0);

      final response = await _supabase
          .from('attendance')
          .select('user_id, status')
          .gte('check_in_time', startDate.toIso8601String())
          .lte('check_in_time', endDate.toIso8601String());

      // Filter by group if provided
      List<dynamic> filteredResponse = response;
      if (groupId != 'all') {
        final users = await _supabase
            .from('user_profiles')
            .select('id')
            .eq('group_id', groupId);

        final userIds = users.map((u) => u['id']).toSet();
        filteredResponse = response
            .where((r) => userIds.contains(r['user_id']))
            .toList();
      }

      int totalPresent = 0;
      int totalLate = 0;
      Set<String> uniqueUsers = {};

      for (final record in filteredResponse) {
        uniqueUsers.add(record['user_id']);
        final status = record['status']?.toString().toLowerCase();
        if (status == 'present') {
          totalPresent++;
        } else if (status == 'late') {
          totalLate++;
        }
      }

      final workDays = _getWorkDaysInMonth(year, month);
      final expectedAttendance = uniqueUsers.length * workDays;

      return MonthlySummary(
        year: year,
        month: month,
        totalEmployees: uniqueUsers.length,
        totalPresent: totalPresent,
        totalLate: totalLate,
        totalAbsent: expectedAttendance - totalPresent - totalLate,
        attendanceRate: expectedAttendance > 0
            ? (totalPresent / expectedAttendance) * 100
            : 0,
        workDays: workDays,
      );
    } catch (e) {
      debugPrint("Error getting monthly summary: $e");
      return MonthlySummary(
        year: year,
        month: month,
        totalEmployees: 0,
        totalPresent: 0,
        totalLate: 0,
        totalAbsent: 0,
        attendanceRate: 0,
        workDays: 0,
      );
    }
  }

  /// Calculate work days in a month (excluding weekends)
  int _getWorkDaysInMonth(int year, int month) {
    int workDays = 0;
    final lastDay = DateTime(year, month + 1, 0).day;

    for (int day = 1; day <= lastDay; day++) {
      final date = DateTime(year, month, day);
      if (date.weekday != DateTime.saturday &&
          date.weekday != DateTime.sunday) {
        workDays++;
      }
    }

    return workDays;
  }

  /// Get productivity trends
  Future<List<ProductivityTrend>> getProductivityTrends({
    required String userId,
    required int weeks,
  }) async {
    try {
      List<ProductivityTrend> trends = [];
      final now = DateTime.now();

      for (int i = weeks - 1; i >= 0; i--) {
        final weekStart = now.subtract(
          Duration(days: now.weekday - 1 + (i * 7)),
        );
        final weekEnd = weekStart.add(const Duration(days: 6));

        final score = await calculateEmployeeScore(
          userId: userId,
          startDate: weekStart,
          endDate: weekEnd,
        );

        trends.add(
          ProductivityTrend(
            weekStart: weekStart,
            weekEnd: weekEnd,
            score: score?.finalScore ?? 0,
            presentDays: score?.presentDays ?? 0,
            lateDays: score?.lateDays ?? 0,
          ),
        );
      }

      return trends;
    } catch (e) {
      debugPrint("Error getting productivity trends: $e");
      return [];
    }
  }

  /// Get department comparison
  Future<List<DepartmentScore>> getDepartmentComparison({
    required String organizationId,
  }) async {
    try {
      final departments = await _supabase
          .from('groups')
          .select('id, group_name')
          .eq('organization_id', organizationId);

      List<DepartmentScore> scores = [];
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      for (final dept in departments) {
        final summary = await getMonthlySummary(
          groupId: dept['id'],
          year: now.year,
          month: now.month,
        );

        scores.add(
          DepartmentScore(
            departmentId: dept['id'],
            departmentName: dept['group_name'],
            attendanceRate: summary.attendanceRate,
            totalEmployees: summary.totalEmployees,
            averageScore:
                summary.attendanceRate, // Using attendance rate as score
          ),
        );
      }

      scores.sort((a, b) => b.averageScore.compareTo(a.averageScore));
      return scores;
    } catch (e) {
      debugPrint("Error getting department comparison: $e");
      return [];
    }
  }

  /// Save performance report
  Future<bool> savePerformanceReport(PerformanceScore score) async {
    try {
      await _supabase.from('performance_reports').insert({
        'user_id': score.userId,
        'period': score.period,
        'total_days': score.totalDays,
        'present_days': score.presentDays,
        'late_days': score.lateDays,
        'absent_days': score.absentDays,
        'attendance_score': score.attendanceScore,
        'punctuality_score': score.punctualityScore,
        'reliability_score': score.reliabilityScore,
        'final_score': score.finalScore,
        'rating': score.rating,
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      debugPrint("Error saving performance report: $e");
      return false;
    }
  }

  /// Get performance history
  Future<List<PerformanceScore>> getPerformanceHistory({
    required String userId,
    int limit = 12,
  }) async {
    try {
      final response = await _supabase
          .from('performance_reports')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map(
            (r) => PerformanceScore(
              userId: r['user_id'],
              period: r['period'],
              totalDays: r['total_days'],
              presentDays: r['present_days'],
              lateDays: r['late_days'],
              absentDays: r['absent_days'],
              attendanceScore: (r['attendance_score'] as num).toDouble(),
              punctualityScore: (r['punctuality_score'] as num).toDouble(),
              reliabilityScore: (r['reliability_score'] as num).toDouble(),
              finalScore: (r['final_score'] as num).toDouble(),
              rating: r['rating'],
              calculatedAt: DateTime.parse(r['created_at']),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint("Error getting performance history: $e");
      return [];
    }
  }
}

/// Performance score model
class PerformanceScore {
  final String userId;
  final String period;
  final int totalDays;
  final int presentDays;
  final int lateDays;
  final int absentDays;
  final double attendanceScore;
  final double punctualityScore;
  final double reliabilityScore;
  final double finalScore;
  final String rating;
  final DateTime calculatedAt;

  PerformanceScore({
    required this.userId,
    required this.period,
    required this.totalDays,
    required this.presentDays,
    required this.lateDays,
    required this.absentDays,
    required this.attendanceScore,
    required this.punctualityScore,
    required this.reliabilityScore,
    required this.finalScore,
    required this.rating,
    required this.calculatedAt,
  });
}

/// Team member score
class TeamMemberScore {
  final String userId;
  final String userName;
  final double score;
  final String rating;

  TeamMemberScore({
    required this.userId,
    required this.userName,
    required this.score,
    required this.rating,
  });
}

/// Heatmap data
class HeatmapData {
  final DateTime date;
  final int value;

  HeatmapData({required this.date, required this.value});
}

/// Monthly summary
class MonthlySummary {
  final int year;
  final int month;
  final int totalEmployees;
  final int totalPresent;
  final int totalLate;
  final int totalAbsent;
  final double attendanceRate;
  final int workDays;

  MonthlySummary({
    required this.year,
    required this.month,
    required this.totalEmployees,
    required this.totalPresent,
    required this.totalLate,
    required this.totalAbsent,
    required this.attendanceRate,
    required this.workDays,
  });
}

/// Productivity trend
class ProductivityTrend {
  final DateTime weekStart;
  final DateTime weekEnd;
  final double score;
  final int presentDays;
  final int lateDays;

  ProductivityTrend({
    required this.weekStart,
    required this.weekEnd,
    required this.score,
    required this.presentDays,
    required this.lateDays,
  });
}

/// Department score
class DepartmentScore {
  final String departmentId;
  final String departmentName;
  final double attendanceRate;
  final int totalEmployees;
  final double averageScore;

  DepartmentScore({
    required this.departmentId,
    required this.departmentName,
    required this.attendanceRate,
    required this.totalEmployees,
    required this.averageScore,
  });
}
