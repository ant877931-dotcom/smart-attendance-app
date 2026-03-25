import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class DateUtilsHelper {
  /// Mengubah DateTime menjadi format lengkap Indonesia
  /// Output: "Senin, 21 Desember 2025"
  static String formatFullDate(DateTime date) {
    return _safeFormat('EEEE, d MMMM yyyy', date);
  }

  /// Format waktu saja untuk log presensi
  /// Output: "08:30"
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  /// Format tanggal singkat untuk kartu/list
  /// Output: "21 Des 2025"
  static String formatShortDate(DateTime date) {
    return _safeFormat('d MMM yyyy', date);
  }

  /// Format standar database (ISO) untuk filter kueri Supabase
  /// Output: "2025-12-21"
  static String formatDbDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// Format gabungan tanggal dan waktu
  /// Output: "21 Des, 14:30"
  static String formatDateTime(DateTime date) {
    return _safeFormat('d MMM, HH:mm', date);
  }

  /// Fungsi internal untuk menangani fallback locale
  static String _safeFormat(String pattern, DateTime date) {
    try {
      return DateFormat(pattern, 'id_ID').format(date);
    } catch (e) {
      // Fallback jika locale id_ID gagal diinisialisasi
      return DateFormat(pattern).format(date);
    }
  }

  /// Inisialisasi lokalisasi (Panggil ini di main.dart)
  static Future<void> initialize() async {
    await initializeDateFormatting('id_ID', null);
  }
}
