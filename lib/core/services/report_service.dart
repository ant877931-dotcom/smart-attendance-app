import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ReportService {
  // Helper untuk mencari value dari berbagai key (Mendukung Hierarki Baru)
  String _getValue(
    Map<String, dynamic> row,
    List<String> possibleKeys, {
    String fallback = '-',
  }) {
    for (var key in possibleKeys) {
      if (row.containsKey(key) &&
          row[key] != null &&
          row[key].toString().isNotEmpty) {
        return row[key].toString();
      }
    }
    return fallback;
  }

  // Format Waktu
  String _formatTime(String rawTime) {
    if (rawTime.isEmpty) return '-';
    try {
      final DateTime dt = DateTime.parse(rawTime);
      return DateFormat('HH:mm').format(dt);
    } catch (e) {
      return rawTime;
    }
  }

  // ===========================================================================
  // 1. EXPORT TO EXCEL (Dengan Hierarki Lengkap)
  // ===========================================================================
  Future<void> exportToExcel(
    List<Map<String, dynamic>> data,
    String fileName,
  ) async {
    var excel = Excel.createExcel();

    String defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Laporan Presensi');
    Sheet sheetObject = excel['Laporan Presensi'];

    // Header dengan Kolom Hierarki Baru
    var headerRow = [
      'Nama Karyawan',
      'Divisi',
      'Tim',
      'Sub-Tim',
      'Kegiatan',
      'Waktu Check-In',
      'Status',
    ];
    sheetObject.appendRow(headerRow.map((e) => TextCellValue(e)).toList());

    for (var row in data) {
      // Format Waktu
      String rawTime = _getValue(row, [
        'time',
        'check_in_time',
        'created_at',
      ], fallback: '');
      String timeStr = _formatTime(rawTime);

      // Ambil Data Hierarki (Hasil Join dari Supabase)
      String divisionVal = _getValue(row, ['group_name', 'division_name']);
      String teamVal = _getValue(row, ['team_name']);
      String subTeamVal = _getValue(row, ['sub_team_name']);

      // Ambil Data Dasar
      String nameVal = _getValue(row, [
        'full_name',
        'user_name',
        'name',
      ], fallback: 'Tanpa Nama');
      String activityVal = _getValue(row, [
        'activity_name',
        'title',
        'activity_title',
      ], fallback: 'Presensi');
      String statusVal = _getValue(row, [
        'status',
        'attendance_status',
      ], fallback: '-');

      sheetObject.appendRow([
        TextCellValue(nameVal),
        TextCellValue(divisionVal),
        TextCellValue(teamVal),
        TextCellValue(subTeamVal),
        TextCellValue(activityVal),
        TextCellValue(timeStr),
        TextCellValue(statusVal),
      ]);
    }

    var fileBytes = excel.save();
    final directory = await getTemporaryDirectory();
    final safeFileName = fileName.replaceAll(RegExp(r'[^\w\s]+'), '');
    final file = File('${directory.path}/$safeFileName.xlsx');

    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes, flush: true);
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Laporan Presensi Excel');
    }
  }

  // ===========================================================================
  // 2. EXPORT TO PDF (Desain Tabel Horizontal / Landscape)
  // ===========================================================================
  Future<void> exportToPdf(List<Map<String, dynamic>> data) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat:
            PdfPageFormat.a4.landscape, // Landscape agar kolom muat banyak
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Center(
                child: pw.Text(
                  "LAPORAN PRESENSI KARYAWAN",
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              border: pw.TableBorder.all(),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              headers: ['Nama', 'Divisi', 'Tim', 'Sub-Tim', 'Waktu', 'Status'],
              data: data.map((row) {
                String rawTime = _getValue(row, [
                  'time',
                  'check_in_time',
                ], fallback: '');
                return [
                  _getValue(row, ['full_name', 'name']),
                  _getValue(row, ['group_name', 'division_name']),
                  _getValue(row, ['team_name']),
                  _getValue(row, ['sub_team_name']),
                  _formatTime(rawTime),
                  _getValue(row, ['status', 'attendance_status']),
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignments: {4: pw.Alignment.center, 5: pw.Alignment.center},
            ),
          ];
        },
      ),
    );

    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}/laporan_presensi_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)], text: 'Laporan Presensi PDF');
  }
}
