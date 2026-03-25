import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

/// ============================================================
/// WhatsApp Notification Service
/// Uses WhatsApp Business API or third-party service
/// ============================================================
class WhatsAppService {
  // Configuration - should be stored in environment variables
  static String? _apiUrl;
  static String? _token;

  /// Initialize WhatsApp service with credentials
  static void init({required String apiUrl, required String token}) {
    _apiUrl = apiUrl;
    _token = token;
  }

  /// Check if service is configured
  static bool get isConfigured => _apiUrl != null && _token != null;

  /// Send WhatsApp message to a phone number
  static Future<bool> sendMessage({
    required String phoneNumber,
    required String message,
  }) async {
    if (!isConfigured) {
      debugPrint("WhatsApp service not configured");
      return false;
    }

    try {
      // Format phone number (remove + and spaces)
      final formattedPhone = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

      final response = await http.post(
        Uri.parse('$_apiUrl/messages'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body:
            '''
        {
          "messaging_product": "whatsapp",
          "to": "$formattedPhone",
          "type": "text",
          "text": {
            "body": "$message"
          }
        }
        ''',
      );

      if (response.statusCode == 200) {
        debugPrint("WhatsApp message sent successfully");
        return true;
      } else {
        debugPrint("WhatsApp error: ${response.statusCode} - ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("WhatsApp exception: $e");
      return false;
    }
  }

  /// Send attendance notification
  static Future<bool> sendAttendanceNotification({
    required String phoneNumber,
    required String memberName,
    required String status, // 'hadir', 'terlambat', 'izin'
    required String activityName,
  }) async {
    String message;

    switch (status.toLowerCase()) {
      case 'hadir':
        message =
            "Assalamu'alaykum wr. wb.\n\n"
            "Yth. Orang Tua/Wali dari *$memberName*,\n"
            "Ananda telah melakukan absensi *HADIR* pada kegiatan:\n"
            "*$activityName*.\n\n"
            "Jazakumullah khair.\n"
            "Hormat kami,\n Sistem Absensi";
        break;
      case 'terlambat':
        message =
            "Assalamu'alaykum wr. wb.\n\n"
            "Yth. Orang Tua/Wali dari *$memberName*,\n"
            "Ananda melakukan absensi *TERLAMBAT* pada kegiatan:\n"
            "*$activityName*.\n\n"
            "Mohon untuk mengingatkan.\n\n"
            "Jazakumullah khair.\n"
            "Hormat kami,\n Sistem Absensi";
        break;
      case 'izin':
        message =
            "Assalamu'alaykum wr. wb.\n\n"
            "Yth. Orang Tua/Wali dari *$memberName*,\n"
            "Ananda absen dengan status *IZIN* pada kegiatan:\n"
            "*$activityName*.\n\n"
            "Jazakumullah khair.\n"
            "Hormat kami,\n Sistem Absensi";
        break;
      default:
        message =
            "Assalamu'alaykum wr. wb.\n\n"
            "Notifikasi Absensi untuk *$memberName*:\n"
            "Status: $status\n"
            " Kegiatan: $activityName";
    }

    return sendMessage(phoneNumber: phoneNumber, message: message);
  }

  /// Send reminder notification
  static Future<bool> sendReminder({
    required String phoneNumber,
    required String activityName,
    required String time,
    required String date,
  }) async {
    final message =
        "Assalamu'alaykum wr. wb.\n\n"
        "🔔 *PENGINGAT*\n\n"
        "Assalamu'alaykum wr. wb.\n\n"
        "Jangan lupa mengikuti kegiatan:\n"
        "*$activityName*\n"
        "📅 Tanggal: $date\n"
        "⏰ Waktu: $time\n\n"
        " sampai jumpa! 😊\n\n"
        "Hormat kami,\n Sistem Absensi";

    return sendMessage(phoneNumber: phoneNumber, message: message);
  }

  /// Send announcement to group
  static Future<bool> sendAnnouncement({
    required List<String> phoneNumbers,
    required String title,
    required String message,
  }) async {
    bool allSent = true;

    for (final phone in phoneNumbers) {
      final success = await sendMessage(
        phoneNumber: phone,
        message: "📢 *PENGUMUMAN*\n\n*$title*\n\n$message",
      );
      if (!success) allSent = false;
    }

    return allSent;
  }
}
