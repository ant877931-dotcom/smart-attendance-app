import 'dart:io';
import 'package:excel/excel.dart' as excel_lib;
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ExportService {
  /// Format waktu lokal untuk tampilan laporan
  String formatLocalTime(dynamic timeData) {
    if (timeData == null) return "--:--";
    String timeString = timeData.toString();
    if (timeString.isEmpty) return "--:--";
    try {
      // Ekstraksi pola jam secara langsung menggunakan RegEx (Anti-Gagal)
      // Pola ini akan menarik angka jam & menit terlepas dari format String ISO/Timestamp
      final match = RegExp(r'(\d{2}):(\d{2})').firstMatch(timeString);
      if (match != null) return "${match.group(1)}:${match.group(2)}";

      return "--:--";
    } catch (e) {
      return "--:--";
    }
  }

  Future<void> exportToExcel(
    List<Map<String, dynamic>> data,
    String fileName,
  ) async {
    try {
      if (data.isEmpty) return;

      var excel = excel_lib.Excel.createExcel();
      String sheetName = 'Laporan Presensi';
      excel.rename(excel.sheets.keys.first, sheetName);
      var sheet = excel[sheetName];

      sheet.appendRow([
        excel_lib.TextCellValue("No"),
        excel_lib.TextCellValue("Nama Lengkap"),
        excel_lib.TextCellValue("Aktivitas"),
        excel_lib.TextCellValue("Status"),
        excel_lib.TextCellValue("Jam Absen (WIB)"),
      ]);

      for (int i = 0; i < data.length; i++) {
        final item = data[i];
        final u = item['user_profiles'] ?? {};
        final act = item['activities'] ?? {};

        sheet.appendRow([
          excel_lib.IntCellValue(i + 1),
          excel_lib.TextCellValue(u['full_name']?.toString() ?? "-"),
          excel_lib.TextCellValue(act['title']?.toString() ?? "-"),
          excel_lib.TextCellValue(
            item['status']?.toString().toUpperCase() ?? "-",
          ),
          excel_lib.TextCellValue(
            formatLocalTime(item['check_in_time'] ?? item['time']),
          ),
        ]);
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        "${dir.path}/${fileName.replaceAll(RegExp(r'[^\w\s]+'), '_')}.xlsx",
      );
      final bytes = excel.save();
      if (bytes != null) {
        await file.writeAsBytes(bytes, flush: true);
        await OpenFilex.open(file.path);
      }
    } catch (e) {
      debugPrint("❌ Export Excel Error: $e");
    }
  }

  Future<void> exportToPdf(
    List<Map<String, dynamic>> data,
    String title,
  ) async {
    try {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          build: (pw.Context context) => [
            pw.Header(
              level: 0,
              child: pw.Text("LAPORAN ABSENSI: ${title.toUpperCase()}"),
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['Nama', 'Status', 'Jam', 'Unit'],
              data: data.map((log) {
                final u = log['user_profiles'] ?? {};
                return [
                  u['full_name'] ?? "-",
                  log['status'] ?? "-",
                  formatLocalTime(log['check_in_time'] ?? log['time']),
                  u['groups']?['group_name'] ?? "-",
                ];
              }).toList(),
            ),
          ],
        ),
      );

      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: 'Laporan_$title.pdf',
      );
    } catch (e) {
      debugPrint("❌ PDF Export Error: $e");
    }
  }

  // 📥 EKSPOR DATA PROFIL KE EXCEL
  Future<void> exportUserProfilesToExcel(
    List<Map<String, dynamic>> users,
  ) async {
    try {
      var excel = excel_lib.Excel.createExcel();
      String sheetName = 'Data Anggota';
      excel.rename(excel.sheets.keys.first, sheetName);
      var sheet = excel[sheetName];

      sheet.appendRow([
        excel_lib.TextCellValue("No"),
        excel_lib.TextCellValue("Nama Lengkap"),
        excel_lib.TextCellValue("Jenis Kelamin"),
        excel_lib.TextCellValue("Pendidikan"),
        excel_lib.TextCellValue("Umur"),
        excel_lib.TextCellValue("Unit Kerja"),
      ]);

      for (int i = 0; i < users.length; i++) {
        final u = users[i];
        sheet.appendRow([
          excel_lib.IntCellValue(i + 1),
          excel_lib.TextCellValue(u['full_name'] ?? ""),
          excel_lib.TextCellValue(u['jenis_kelamin'] ?? ""),
          excel_lib.TextCellValue(u['pendidikan'] ?? ""),
          excel_lib.IntCellValue(u['umur'] ?? 0),
          excel_lib.TextCellValue(u['groups']?['group_name'] ?? "-"),
        ]);
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        "${dir.path}/Data_Anggota_${DateTime.now().millisecondsSinceEpoch}.xlsx",
      );
      await file.writeAsBytes(excel.save()!);
      await OpenFilex.open(file.path);
    } catch (e) {
      debugPrint("Excel Export Error: $e");
    }
  }
}
