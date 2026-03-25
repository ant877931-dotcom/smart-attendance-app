import 'dart:io';
import 'dart:math';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:printing/printing.dart';
import 'package:smart_attendance/core/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:smart_attendance/models/attendance_model.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_attendance/core/services/secure_offline_service.dart';

// Class Trend untuk Grafik
class AttendanceTrend {
  final DateTime date;
  final int count;
  AttendanceTrend({required this.date, required this.count});
}

class AttendanceService {
  final SupabaseClient _supabase;
  final SecureOfflineService _offlineService;

  AttendanceService({
    SupabaseClient? supabase,
    SecureOfflineService? offlineService,
  }) : _supabase = supabase ?? Supabase.instance.client,
       _offlineService = offlineService ?? secureOfflineService;

  // ===========================================================================
  // PERBAIKAN: FETCH HISTORY & REPORT (UNTUK SUPER ADMIN & HIERARKI)
  // ===========================================================================

  Future<List<Map<String, dynamic>>> fetchActivitiesHistory(
    Map<String, dynamic> userProfile,
  ) async {
    try {
      // 🛡️ NORMALISASI ROLE: Menangani "Super Admin", "super_admin", atau "SUPER ADMIN"
      final String rawRole = (userProfile['role'] ?? 'employee').toString();
      final String role = rawRole.trim().toLowerCase().replaceAll(' ', '_');

      debugPrint(
        "🔍 Debug Role: $role",
      ); // Cek di terminal Anda apakah sudah 'super_admin'

      var query = _supabase.from('activities').select('*, groups(group_name)');

      // 🛡️ LOGIKA SCOPING:
      // Hanya filter group_id jika role BUKAN super_admin.
      // Jika super_admin, lewati blok ini agar semua data ditarik.
      if (role != 'super_admin') {
        final String groupId = (userProfile['group_id'] ?? '').toString();
        if (groupId.isNotEmpty) {
          query = query.eq('group_id', groupId);
        } else {
          return []; // Jika pimpinan tapi grup kosong, jangan tampilkan data unit lain
        }
      }

      final response = await query.order('created_at', ascending: false);

      // Gunakan helper _safeMapList untuk proteksi null
      return _safeMapList(response);
    } catch (e) {
      debugPrint("❌ Service Error fetchActivitiesHistory: $e");
      return [];
    }
  }

  // Tambahkan helper ini di bawah class AttendanceService jika belum ada
  List<Map<String, dynamic>> _safeMapList(dynamic response) {
    if (response == null) return [];
    final List<dynamic> rawList = response as List;
    return rawList
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  // Helper untuk menginjeksi key 'time' ke semua hasil query presensi agar terbaca oleh UI
  List<Map<String, dynamic>> _injectFormattedTime(
    List<Map<String, dynamic>> list,
  ) {
    for (var item in list) {
      String rawTime = item['check_in_time']?.toString() ?? "";
      String formattedTime = "--:--";
      if (rawTime.isNotEmpty) {
        final match = RegExp(r'(\d{2}):(\d{2})').firstMatch(rawTime);
        if (match != null) {
          formattedTime = "${match.group(1)}:${match.group(2)}";
        }
      }
      item['time'] = formattedTime;

      String rawOutTime = item['check_out_time']?.toString() ?? "";
      String formattedOutTime = "--:--";
      if (rawOutTime.isNotEmpty) {
        final matchOut = RegExp(r'(\d{2}):(\d{2})').firstMatch(rawOutTime);
        if (matchOut != null) {
          formattedOutTime = "${matchOut.group(1)}:${matchOut.group(2)}";
        }
      }
      item['out_time'] = formattedOutTime;
    }
    return list;
  }

  Future<List<Map<String, dynamic>>> fetchAttendanceReport({
    required Map<String, dynamic> profile,
    String? gender,
    String? education,
    String? maritalStatus,
  }) async {
    try {
      final String role = (profile['role'] ?? '').toString().toLowerCase();

      var query = _supabase
          .from('attendance')
          .select('*, user_profiles!inner(*), activities(title)');

      // 🛡️ FILTER HIERARKI
      if (role == 'super_admin') {
        // Akses Global
      } else if (role == 'sub_team_lead') {
        query = query.eq('user_profiles.sub_team_id', profile['sub_team_id']);
      } else if (role == 'team_lead') {
        query = query.eq('user_profiles.team_id', profile['team_id']);
      } else {
        query = query.eq('user_profiles.group_id', profile['group_id']);
      }

      // 🔍 FILTER DEMOGRAFI (Jika dipilih di UI)
      if (gender != null) query = query.eq('user_profiles.gender', gender);
      if (education != null)
        query = query.eq('user_profiles.education', education);
      if (maritalStatus != null)
        query = query.eq('user_profiles.marital_status', maritalStatus);

      // FIX: Tabel attendance tidak punya created_at, gunakan check_in_time
      final data = await query.order('check_in_time', ascending: false);
      return _injectFormattedTime(List<Map<String, dynamic>>.from(data));
    } catch (e) {
      debugPrint("❌ Error fetchAttendanceReport: $e");
      return [];
    }
  }

  // ===========================================================================
  // FITUR 1: OFFLINE MODE HELPERS (UTC CONSISTENCY)
  // ===========================================================================

  Future<void> _saveToLocalQueue(
    int actId,
    String qr,
    double lat,
    double long,
  ) async {
    await _offlineService.savePendingAttendance(
      activityId: actId,
      qrCode: qr,
      latitude: lat,
      longitude: long,
      timestamp: DateTime.now(),
    );
    debugPrint("💾 OFFLINE MODE: Data tersimpan aman di HP.");
  }

  Future<void> syncPendingAttendance() async {
    final connectivityResult = await (Connectivity().checkConnectivity());
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final pending = await _offlineService.getPendingAttendance();
    if (pending.isEmpty) return;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    bool allSynced = true;
    for (var item in pending) {
      try {
        // 1. Ambil data kegiatan untuk cek batas keterlambatan
        final activityId = item['activity_id'];
        final activityData = await _supabase
            .from('activities')
            .select('late_limit')
            .eq('id', activityId)
            .maybeSingle();

        String status = 'present';

        // 2. Hitung status berdasarkan waktu check-in yang tersimpan
        if (activityData != null && activityData['late_limit'] != null) {
          final checkInTime = DateTime.parse(item['timestamp']);

          String lateLimitStr = activityData['late_limit'].toString();

          String cleanLateLimit = lateLimitStr
              .split('+')[0]
              .split('Z')[0]
              .replaceFirst(' ', 'T');
          final lateLimit = DateTime.parse(cleanLateLimit);

          DateTime normalizedLateLimit = DateTime(
            checkInTime.year,
            checkInTime.month,
            checkInTime.day,
            lateLimit.hour,
            lateLimit.minute,
          );

          if (checkInTime.isAfter(normalizedLateLimit)) {
            status = 'late';
          }
        }

        await _supabase.from('attendance').insert({
          'user_id': user.id,
          'activity_id': item['activity_id'],
          'check_in_time': item['timestamp'],
          'status': status,
          'location_lat': item['latitude'],
          'location_long': item['longitude'],
        });
      } catch (e) {
        allSynced = false;
        debugPrint("Sync failed for item: $e");
      }
    }
    if (allSynced) {
      await _offlineService.clearPendingData();
    }
  }

  // ===========================================================================
  // FITUR 2: ANTI FAKE GPS (CYBER SECURITY)
  // ===========================================================================

  Future<Position> determinePosition() =>
      ServiceLocator.instance.locationService.determinePosition();

  // ===========================================================================
  // FITUR 3: AI CHATBOT (S.A.R.A)
  // ===========================================================================

  // ===========================================================================
  // FITUR 4: CORE ATTENDANCE (HIERARCHY & CHAIN OF COMMAND)
  // ===========================================================================

  // Helper untuk normalisasi kode QR
  String _normalizeQrCode(String qrCode) {
    // Hapus prefix "QR-ACT-" jika ada
    if (qrCode.startsWith("QR-ACT-")) {
      return qrCode.substring(7);
    }
    // Hapus prefix "QR-" jika ada
    if (qrCode.startsWith("QR-")) {
      return qrCode.substring(3);
    }
    // Hapus prefix "ACT-" jika ada
    if (qrCode.startsWith("ACT-")) {
      return qrCode.substring(4);
    }
    return qrCode;
  }

  Future<String> submitAttendance({
    required int activityId,
    required String scannedQr,
    required double lat,
    required double long,
  }) async {
    // 1. Cek Koneksi Internet
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      // Jika offline, simpan ke antrean lokal HP
      await _saveToLocalQueue(activityId, scannedQr, lat, long);
      return "OFFLINE: Absen disimpan lokal.";
    }

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return "Error: Sesi berakhir.";

      // 2. Cari kegiatan di database (Robust Matching)
      Map<String, dynamic>? act;

      // Bersihkan dan ekstrak QR (berjaga-jaga jika QR berupa URL atau JSON)
      String cleanQr = scannedQr.trim();
      try {
        if (cleanQr.startsWith('{')) {
          final data = jsonDecode(cleanQr);
          cleanQr = (data['qr_image_url'] ?? data['id'] ?? cleanQr).toString();
        } else if (cleanQr.startsWith('http')) {
          final uri = Uri.parse(cleanQr);
          cleanQr =
              uri.queryParameters['qr'] ??
              uri.queryParameters['id'] ??
              uri.pathSegments.last;
        }
      } catch (_) {}

      final String normalizedScan = _normalizeQrCode(cleanQr);

      // Percobaan 1: Cocokkan langsung ke qr_image_url
      act = await _supabase
          .from('activities')
          .select()
          .eq('qr_image_url', cleanQr)
          .maybeSingle();

      // Percobaan 2: Cocokkan ID jika QR ternyata memuat ID angka
      if (act == null && int.tryParse(normalizedScan) != null) {
        act = await _supabase
            .from('activities')
            .select()
            .eq('id', int.parse(normalizedScan))
            .maybeSingle();
      }

      // Percobaan 3: Gunakan ID dari Layar (Fallback dengan toleransi tinggi)
      if (act == null) {
        final actById = await _supabase
            .from('activities')
            .select()
            .eq('id', activityId)
            .maybeSingle();

        if (actById == null) {
          return "Error: Kegiatan tidak ditemukan di database.";
        }

        final String dbQr = (actById['qr_image_url'] ?? actById['id'])
            .toString();
        final String normDbQr = _normalizeQrCode(dbQr);

        // Toleransi: Jika teks sama, atau saling mengandung (subset)
        if (cleanQr.toLowerCase() == dbQr.toLowerCase() ||
            normalizedScan == normDbQr ||
            cleanQr.contains(normDbQr) ||
            dbQr.contains(normalizedScan)) {
          act = actById;
        } else {
          // Tampilkan teks yang dipindai agar Anda tahu alasan ketidakcocokannya
          return "QR Code tidak valid.\nScan: '$cleanQr'\nDB: '$dbQr'";
        }
      }

      final int resolvedActivityId = act['id'];

      // 4. Validasi Jarak (Radius)
      double dist = Geolocator.distanceBetween(
        lat,
        long,
        act['latitude'],
        act['longitude'],
      );

      if (dist > (act['radius_meters'] ?? 100)) {
        return "Terlalu jauh (${dist.toStringAsFixed(0)}m dari lokasi).";
      }

      final now = DateTime.now();

      // 5. Cek absensi yang sudah ada untuk membedakan check-in dan check-out
      final existingAttendance = await _supabase
          .from('attendance')
          .select()
          .eq('user_id', user.id)
          .eq('activity_id', resolvedActivityId)
          .maybeSingle();

      // Jika sudah ada data absensi (artinya sudah check-in)
      if (existingAttendance != null) {
        // Cek apakah juga sudah check-out
        if (existingAttendance['check_out_time'] != null) {
          return "Gagal: Anda sudah check-in dan check-out untuk kegiatan ini.";
        }

        // Jika belum, lakukan proses check-out
        await _supabase
            .from('attendance')
            .update({
              'check_out_time': now.toIso8601String(),
              // Tambahkan lokasi checkout jika perlu dengan membuat kolom baru di tabel Anda
              // 'location_lat_checkout': lat,
              // 'location_long_checkout': long,
            })
            .eq('id', existingAttendance['id']);

        _handleAttendanceNotifications(
          user.id,
          'check_out',
          act['title'] ?? "Kegiatan",
        );
        return "SUKSES: Check-out berhasil.";
      }

      // Jika belum ada data sama sekali, lakukan proses check-in
      // 5. Penentuan Status (Hadir vs Terlambat)
      String status = 'present';
      if (act['late_limit'] != null) {
        String lateLimitStr = act['late_limit'].toString();

        // FIX TIMEZONE: Hapus penanda offset dari database untuk memastikan kita membaca jam murni lokal
        String cleanLateLimit = lateLimitStr
            .split('+')[0]
            .split('Z')[0]
            .replaceFirst(' ', 'T');
        DateTime lateLimit = DateTime.parse(cleanLateLimit);

        // WORKAROUND SUPER AMAN: Mengabaikan perbedaan "Tanggal" akibat salah input
        // atau pengujian beda hari. Hanya membandingkan Jam dan Menit di hari yang sama.
        DateTime normalizedLateLimit = DateTime(
          now.year,
          now.month,
          now.day,
          lateLimit.hour,
          lateLimit.minute,
        );

        debugPrint(
          "⏰ Waktu Sekarang: $now | Batas Telat: $normalizedLateLimit",
        );
        if (now.isAfter(normalizedLateLimit)) {
          status = 'late';
        }
      }

      // 6. Simpan Data ke Database (Check-in)
      await _supabase.from('attendance').insert({
        'user_id': user.id,
        'activity_id': resolvedActivityId,
        'check_in_time': now.toIso8601String(),
        'status': status,
        'location_lat': lat,
        'location_long': long,
      });

      _handleAttendanceNotifications(
        user.id,
        status,
        act['title'] ?? "Kegiatan",
      );

      return status == 'late'
          ? "SUKSES: Check-in terlambat."
          : "SUKSES: Check-in tepat waktu.";
    } catch (e) {
      debugPrint("❌ Submit Attendance Error: $e");
      return "Error: $e";
    }
  }

  /// Helper untuk menangani berbagai jenis notifikasi setelah absen
  Future<void> _handleAttendanceNotifications(
    String userId,
    String status,
    String activityName,
  ) async {
    // 1. In-App Notification
    _notifySuperior(userId, status, activityName);

    // 2. WhatsApp Notification (Jika diaktifkan)
    // _sendWhatsAppNotification(userId: userId, status: status, activityName: activityName);
  }

  Future<void> _notifySuperior(
    String userId,
    String status,
    String activityName,
  ) async {
    try {
      final profile = await _supabase
          .from('user_profiles')
          .select('full_name, parent_id')
          .eq('id', userId)
          .single();

      if (profile['parent_id'] != null) {
        final timeString = DateFormat('HH:mm').format(DateTime.now());

        String title;
        String body;

        switch (status) {
          case 'late':
            title = "⚠️ Karyawan Terlambat";
            body =
                "${profile['full_name']} check-in terlambat di '$activityName'.";
            break;
          case 'check_out':
            title = "🏁 Check-out Berhasil";
            body =
                "${profile['full_name']} telah check-out dari '$activityName'.";
            break;
          default: // 'present' and others
            title = "✅ Check-in Berhasil";
            body = "${profile['full_name']} telah check-in di '$activityName'.";
            break;
        }

        await NotificationService().sendNotification(
          recipientId: profile['parent_id'],
          title: title,
          body: body,
        );
      }
    } catch (e) {
      debugPrint("Notification Error: $e");
    }
  }

  /// Send WhatsApp notification to user's guardian
  Future<void> _sendWhatsAppNotification({
    required String userId,
    required String status,
    required String activityName,
  }) async {
    try {
      // Import the WhatsApp service
      // Note: You need to configure WhatsApp API first
      final profile = await _supabase
          .from('user_profiles')
          .select('full_name, phone_number')
          .eq('id', userId)
          .single();

      // Check if phone number exists
      final phoneNumber = profile['phone_number'];
      if (phoneNumber == null || phoneNumber.isEmpty) {
        debugPrint("No phone number found for user");
        return;
      }

      // Use WhatsApp service if configured
      // Uncomment after configuring WhatsApp API:
      /*
      if (WhatsAppService.isConfigured) {
        await WhatsAppService.sendAttendanceNotification(
          phoneNumber: phoneNumber,
          memberName: profile['full_name'],
          status: status,
          activityName: activityName,
        );
      }
      */

      debugPrint("WhatsApp notification prepared for: ${profile['full_name']}");
    } catch (e) {
      debugPrint("WhatsApp Notification Error: $e");
    }
  }

  // ===========================================================================
  // DASHBOARD & REPORTS (MULTI-LEVEL SUPPORT)
  // ===========================================================================

  Future<Map<String, int>> fetchDashboardSummary() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return {'late': 0, 'missing': 0};

    final profile = await _supabase
        .from('user_profiles')
        .select()
        .eq('id', user.id)
        .single();
    final String role = profile['role'];
    final startDay = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    ).toUtc().toIso8601String();

    var queryLate = _supabase
        .from('attendance')
        .select('id, user_profiles!inner(*)')
        .eq('status', 'late')
        .gte('check_in_time', startDay);
    var queryTotal = _supabase.from('user_profiles').select('id');
    var queryPresent = _supabase
        .from('attendance')
        .select('user_id, user_profiles!inner(*)')
        .gte('check_in_time', startDay);

    // Logic Hierarki 4-Level
    if (role == 'division_head') {
      queryLate = queryLate.eq('user_profiles.group_id', profile['group_id']);
      queryTotal = queryTotal.eq('group_id', profile['group_id']);
      queryPresent = queryPresent.eq(
        'user_profiles.group_id',
        profile['group_id'],
      );
    } else if (role == 'team_lead') {
      queryLate = queryLate.eq('user_profiles.team_id', profile['team_id']);
      queryTotal = queryTotal.eq('team_id', profile['team_id']);
      queryPresent = queryPresent.eq(
        'user_profiles.team_id',
        profile['team_id'],
      );
    } else if (role == 'sub_team_lead') {
      queryLate = queryLate.eq(
        'user_profiles.sub_team_id',
        profile['sub_team_id'],
      );
      queryTotal = queryTotal.eq('sub_team_id', profile['sub_team_id']);
      queryPresent = queryPresent.eq(
        'user_profiles.sub_team_id',
        profile['sub_team_id'],
      );
    }

    final resLate = await queryLate.count(CountOption.exact);
    final resTotal = await queryTotal.count(CountOption.exact);
    final resPresent = await queryPresent.count(CountOption.exact);

    return {
      'late': resLate.count,
      'missing': (resTotal.count - resPresent.count).clamp(0, 9999),
    };
  }

  Future<List<Map<String, dynamic>>> fetchActivities() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];
    final userData = await _supabase
        .from('user_profiles')
        .select('group_id')
        .eq('id', user.id)
        .maybeSingle();
    final groupId = userData?['group_id'];
    if (groupId == null) return [];
    final res = await _supabase
        .from('activities')
        .select()
        .eq('group_id', groupId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchAllLogs({
    required int limit,
    required int offset,
  }) async {
    try {
      final response = await _supabase
          .from('attendance')
          .select(
            '*, user_profiles!attendance_user_id_fkey(full_name, groups!fk_user_group(group_name))',
          )
          .order('check_in_time', ascending: false)
          .range(offset, offset + limit - 1);
      return _injectFormattedTime(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      throw Exception('$e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchRecentAttendanceLogs({
    int limit = 5,
  }) async {
    try {
      final response = await _supabase
          .from('attendance')
          .select('*, user_profiles(full_name), activities(title)')
          .order('check_in_time', ascending: false)
          .limit(limit);
      return _injectFormattedTime(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      debugPrint("❌ Error fetchRecentAttendanceLogs: $e");
      return [];
    }
  }

  // DASHBOARD STATISTIK

  Future<List<AttendanceTrend>> fetchWeeklyTrend() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    final userData = await _supabase
        .from('user_profiles')
        .select('role, group_id')
        .eq('id', user.id)
        .maybeSingle();
    final role = userData?['role'];
    final groupId = userData?['group_id'];

    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 6));

    var query = _supabase
        .from('attendance')
        .select('check_in_time, user_profiles!inner(group_id)')
        .gte('check_in_time', startDate.toIso8601String());

    if (role != 'super_admin' && role != 'admin' && groupId != null) {
      query = query.eq('user_profiles.group_id', groupId);
    }

    final List<dynamic> data = await query;

    Map<String, int> grouped = {};
    for (var item in data) {
      final date = DateTime.parse(item['check_in_time']).toLocal();
      final key = _getDayName(date.weekday);
      grouped[key] = (grouped[key] ?? 0) + 1;
    }

    List<AttendanceTrend> trends = [];
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final dayName = _getDayName(d.weekday);
      trends.add(AttendanceTrend(date: d, count: grouped[dayName] ?? 0));
    }
    return trends;
  }

  String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  Future<List<AttendanceSummary>?> fetchGroupSummaryStats(
    String groupId,
  ) async {
    try {
      final response = await _supabase.rpc(
        'get_group_attendance_summary',
        params: {'target_group_id': groupId},
      );
      return (response as List)
          .map(
            (item) => AttendanceSummary(
              status: item['status'],
              count: (item['count'] as num).toInt(),
            ),
          )
          .toList();
    } catch (e) {
      return null;
    }
  }

  Future<List<AttendanceTrend>> fetchGroupWeeklyTrend(String groupId) async {
    try {
      final response = await _supabase.rpc(
        'get_group_weekly_trend',
        params: {'target_group_id': groupId},
      );
      return (response as List)
          .map(
            (item) => AttendanceTrend(
              date: DateTime.parse(item['attendance_date']),
              count: (item['total_count'] as num).toInt(),
            ),
          )
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteActivity(String id) async {
    await _supabase.from('activities').delete().eq('id', id);
  }

  Future<Map<String, dynamic>?> getTodayAttendance() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).toIso8601String();
    final end = DateTime(
      now.year,
      now.month,
      now.day,
      23,
      59,
      59,
    ).toIso8601String();
    return await _supabase
        .from('attendance')
        .select()
        .eq('user_id', user.id)
        .gte('check_in_time', start)
        .lte('check_in_time', end)
        .maybeSingle();
  }

  Future<void> performCheckIn(
    double lat,
    double long,
    String status, {
    int? activityId,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception("User null");
    await _supabase.from('attendance').insert({
      'user_id': user.id,
      'check_in_time': DateTime.now().toIso8601String(),
      'location_check_in': 'POINT($long $lat)',
      'status': status,
      'activity_id': activityId,
    });
  }

  Future<List<Map<String, dynamic>>> fetchEmployeeHistory() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];
    final res = await _supabase
        .from('attendance')
        .select()
        .eq('user_id', user.id)
        .order('check_in_time', ascending: false);
    return _injectFormattedTime(List<Map<String, dynamic>>.from(res));
  }

  // FETCH KEGIATAN (3 KATEGORI)
  Future<Map<String, List<Map<String, dynamic>>>>
  fetchCategorizedActivities() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      final userProfile = await _supabase
          .from('user_profiles')
          .select('group_id')
          .eq('id', userId!)
          .maybeSingle();

      final String myGroupId = (userProfile?['group_id'] ?? "").toString();

      final List<dynamic> allData = await _supabase
          .from('activities')
          .select('*, groups(group_name)')
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> allActivities =
          List<Map<String, dynamic>>.from(allData);

      return {
        'global': allActivities
            .where((act) => act['group_id'] == null)
            .toList(),
        'my_group': allActivities
            .where(
              (act) =>
                  act['group_id'] != null &&
                  act['group_id'].toString() == myGroupId,
            )
            .toList(),
        'others': allActivities
            .where(
              (act) =>
                  act['group_id'] != null &&
                  act['group_id'].toString() != myGroupId,
            )
            .toList(),
      };
    } catch (e) {
      print("Error Fetching Categorized Activities: $e");
      return {'global': [], 'my_group': [], 'others': []};
    }
  }

  // REQUEST IZIN
  Future<bool> submitLeaveRequest({
    required int activityId,
    required String type,
    required String reason,
    required File attachmentFile,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      final String fileName =
          '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _supabase.storage.from('leaves').upload(fileName, attachmentFile);
      final String publicUrl = _supabase.storage
          .from('leaves')
          .getPublicUrl(fileName);

      final userData = await _supabase
          .from('user_profiles')
          .select('group_id')
          .eq('id', user.id)
          .maybeSingle();

      await _supabase.from('leave_requests').insert({
        'user_id': user.id,
        'group_id': userData?['group_id'],
        'activity_id': activityId,
        'type': type,
        'reason': reason,
        'attachment_url': publicUrl,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      debugPrint("Gagal Submit Izin: $e");
      return false;
    }
  }

  // ===========================================================================
  // SUBMIT ABSENSI (Dengan Offline Mode & Anti Fake GPS Via Public Call)
  // ===========================================================================

  // CREATE ACTIVITY
  Future<void> createActivity({
    required String name,
    required String description,
    required String? groupId,
    required DateTime startTime,
    required DateTime lateLimit,
    required DateTime endTime,
  }) async {
    final user = _supabase.auth.currentUser;
    final qrString = "QR-ACT-${DateTime.now().millisecondsSinceEpoch}";

    await _supabase.from('activities').insert({
      'title': name,
      'description': description,
      'group_id': groupId,
      'created_by': user?.id,
      'qr_image_url': qrString,
      'start_time': startTime
          .toUtc()
          .toIso8601String(), // Pastikan tersimpan dalam UTC
      'late_limit': lateLimit
          .toUtc()
          .toIso8601String(), // Pastikan tersimpan dalam UTC
      'end_time': endTime
          .toUtc()
          .toIso8601String(), // Pastikan tersimpan dalam UTC
    });
  }

  // FETCH REKAP
  Future<List<Map<String, dynamic>>> fetchAttendanceRecap() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final userData = await _supabase
          .from('user_profiles')
          .select('role, group_id')
          .eq('id', user.id)
          .single();

      final String role = userData['role'];
      final String? groupId = userData['group_id']?.toString();

      var query = _supabase.from('attendance_recap_view').select('*');

      if (role == 'group_head' && groupId != null) {
        query = query.eq('group_id', groupId);
      }

      final response = await query.order('activity_name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error Rekap: $e");
      return [];
    }
  }

  // EXPORT EXCEL

  // FETCH REPORT
  Future<List<Map<String, dynamic>>> fetchReportsByRole({
    required DateTime selectedDate,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final profile = await _supabase
          .from('user_profiles')
          .select('role, group_id')
          .eq('id', user.id)
          .single();

      final String role = profile['role'];
      final String? groupId = profile['group_id']?.toString();

      final startOfDay = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
      );
      final endOfDay = startOfDay.add(const Duration(days: 1));

      var query = _supabase
          .from('attendance')
          .select(
            '*, user_profiles!inner(full_name, group_id), activities!inner(title)',
          );

      if (role == 'employee') {
        query = query.eq('user_id', user.id);
      } else if (role == 'group_head') {
        if (groupId != null) {
          query = query.eq('user_profiles.group_id', groupId);
        }
      }

      final response = await query
          .gte('check_in_time', startOfDay.toIso8601String())
          .lt('check_in_time', endOfDay.toIso8601String())
          .order('check_in_time', ascending: false);

      return _injectFormattedTime(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      debugPrint("Error Filter Report: $e");
      return [];
    }
  }

  // FINAL REPORT (LOGIKA ALPHA & GLOBAL/DIVISI)
  Future<List<Map<String, dynamic>>> fetchReportsByActivity({
    required String activityId,
  }) async {
    try {
      final activityInfo = await _supabase
          .from('activities')
          .select('group_id, title')
          .eq('id', activityId)
          .single();

      final String? activityGroupId = activityInfo['group_id']?.toString();
      final String activityName = activityInfo['title'] ?? "Kegiatan";

      var usersQuery = _supabase
          .from('user_profiles')
          .select('id, full_name')
          .eq('role', 'employee');

      if (activityGroupId != null) {
        usersQuery = usersQuery.eq('group_id', activityGroupId);
      }

      final allEmployees = List<Map<String, dynamic>>.from(await usersQuery);

      final attendanceFuture = _supabase
          .from('attendance')
          .select('user_id, check_in_time, check_out_time, status')
          .eq('activity_id', activityId);

      final leaveFuture = _supabase
          .from('leave_requests')
          .select('user_id, type')
          .eq('activity_id', activityId)
          .eq('status', 'approved');

      final results = await Future.wait([attendanceFuture, leaveFuture]);
      final attendanceData = List<Map<String, dynamic>>.from(results[0]);
      final leaveData = List<Map<String, dynamic>>.from(results[1]);

      Map<String, Map<String, dynamic>> processedStatus = {};

      for (var item in attendanceData) {
        String rawTime = item['check_in_time']?.toString() ?? "";
        String formattedTime = "--:--";
        if (rawTime.isNotEmpty) {
          final match = RegExp(r'(\d{2}):(\d{2})').firstMatch(rawTime);
          if (match != null)
            formattedTime = "${match.group(1)}:${match.group(2)}";
        }

        String rawOutTime = item['check_out_time']?.toString() ?? "";
        String formattedOutTime = "--:--";
        if (rawOutTime.isNotEmpty) {
          final matchOut = RegExp(r'(\d{2}):(\d{2})').firstMatch(rawOutTime);
          if (matchOut != null)
            formattedOutTime = "${matchOut.group(1)}:${matchOut.group(2)}";
        }

        processedStatus[item['user_id']] = {
          'time': formattedTime, // Format tampilan siap pakai untuk UI
          'out_time': formattedOutTime,
          'raw_time': rawTime, // Data asli untuk keperluan export
          'raw_out_time': rawOutTime,
          'status': item['status'].toString(),
        };
      }

      for (var item in leaveData) {
        processedStatus[item['user_id']] = {
          'time': '--:--',
          'out_time': '--:--',
          'raw_time': null,
          'raw_out_time': null,
          'status': item['type'].toString().toUpperCase(),
        };
      }

      List<Map<String, dynamic>> finalReportList = [];

      for (var employee in allEmployees) {
        final userId = employee['id'];
        final userName = employee['full_name'];

        if (processedStatus.containsKey(userId)) {
          final data = processedStatus[userId]!;
          finalReportList.add({
            // Format Lama (Bila dibutuhkan oleh UI lama)
            'user_name': userName,
            'activity_name': activityName,
            'time': data['time'],
            'out_time': data['out_time'],

            // Format Standar Relasi Supabase (Agar UI mendeteksi key yang sama dengan laporan lain)
            'user_profiles': {'full_name': userName},
            'activities': {'title': activityName},
            'check_in_time':
                data['raw_time'], // Gunakan raw_time agar konsisten saat diexport
            'check_out_time': data['raw_out_time'],
            'status': data['status'],
          });
        } else {
          // Hanya masukkan 'ALPHA' jika ini kegiatan DIVISI
          if (activityGroupId != null) {
            finalReportList.add({
              'user_name': userName,
              'activity_name': activityName,
              'time': '--:--',
              'out_time': '--:--',
              'user_profiles': {'full_name': userName},
              'activities': {'title': activityName},
              'check_in_time': null,
              'check_out_time': null,
              'status': 'ALPHA',
            });
          }
        }
      }

      finalReportList.sort(
        (a, b) => (a['user_name'] as String).toLowerCase().compareTo(
          (b['user_name'] as String).toLowerCase(),
        ),
      );

      return finalReportList;
    } catch (e) {
      debugPrint("Error Fetching Full Report: $e");
      return [];
    }
  }

  Future<String?> addActivity(String name, double radius) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      // 1. Ambil profil pimpinan untuk mendapatkan ID Unit-nya
      final profile = await _supabase
          .from('user_profiles')
          .select('group_id, team_id, sub_team_id')
          .eq('id', user.id)
          .single();

      // 2. Tentukan koordinat lokasi pimpinan saat ini
      Position pos = await determinePosition();

      // 3. Buat Kode QR unik (Placeholder string)
      final String qrCode = "QR-ACT-${DateTime.now().millisecondsSinceEpoch}";

      // 4. Simpan ke tabel activities dengan scoping hierarki
      final res = await _supabase
          .from('activities')
          .insert({
            'title': name,
            'radius_meters': radius.toInt(),
            'latitude': pos.latitude,
            'longitude': pos.longitude,
            'group_id': profile['group_id'], // Mewarisi ID Divisi
            'team_id': profile['team_id'], // Mewarisi ID Tim
            'sub_team_id': profile['sub_team_id'], // Mewarisi ID Sub-Tim
            'qr_image_url': qrCode,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          })
          .select()
          .single();

      return res['id'].toString();
    } catch (e) {
      debugPrint("❌ Error addActivity: $e");
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAttendanceByActivity({
    required String activityId,
    String? gender,
    String? education,
    String? maritalStatus,
  }) async {
    try {
      var query = _supabase
          .from('attendance')
          .select('*, user_profiles!inner(*)')
          .eq('activity_id', activityId);

      // Filter dinamis berdasarkan profil user
      if (gender != null) query = query.eq('user_profiles.gender', gender);
      if (education != null)
        query = query.eq('user_profiles.education', education);
      if (maritalStatus != null)
        query = query.eq('user_profiles.marital_status', maritalStatus);

      final response = await query.order('check_in_time', ascending: false);
      return _injectFormattedTime(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      debugPrint("❌ Error fetchAttendanceByActivity: $e");
      return [];
    }
  }

  // ===========================================================================
  // REFACTORING HELPERS (Moved from UI)
  // ===========================================================================

  Future<Map<String, dynamic>?> fetchUserProfileWithHierarchy(
    String userId,
  ) async {
    try {
      return await _supabase
          .from('user_profiles')
          .select(
            '*, groups(group_name), teams(team_name), sub_teams(sub_team_name)',
          )
          .eq('id', userId)
          .maybeSingle();
    } catch (e) {
      debugPrint("Error fetchUserProfileWithHierarchy: $e");
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchRegistrationTokens(
    String userId,
  ) async {
    try {
      final response = await _supabase
          .from('registration_tokens')
          .select('*, teams(team_name)')
          .eq('created_by', userId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error fetchRegistrationTokens: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>?> fetchDailyStatsRPC() async {
    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final response = await _supabase.rpc(
        'get_daily_stats',
        params: {'query_date': todayStr},
      );
      return response as Map<String, dynamic>?;
    } catch (e) {
      debugPrint("Error fetchDailyStatsRPC: $e");
      return null;
    }
  }
}
