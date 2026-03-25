import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as excel_lib;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/ui/common/location_picker_page.dart';

class ActivityManagePage extends StatefulWidget {
  final Map<String, dynamic> userProfile;

  const ActivityManagePage({super.key, required this.userProfile});

  @override
  State<ActivityManagePage> createState() => _ActivityManagePageState();
}

class _ActivityManagePageState extends State<ActivityManagePage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final AttendanceService _service = AttendanceService();

  // --- FORM STATE ---
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _radiusController = TextEditingController(text: '200');
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _lateTime = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  bool _isSaving = false;

  // Selected location state
  double? _selectedLatitude;
  double? _selectedLongitude;
  double? _selectedRadius;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _emeraldDark = const Color(0xFF1B4332);

  // ===========================================================================
  // 1. HELPER: FORMAT WAKTU & EKSPOR
  // ===========================================================================

  String _formatLocalTime(String? timeString) {
    if (timeString == null || timeString.isEmpty) return "--:--";
    try {
      // Ekstraksi pola jam secara langsung menggunakan RegEx (Anti-Gagal)
      final match = RegExp(r'(\d{2}):(\d{2})').firstMatch(timeString);
      if (match != null) return "${match.group(1)}:${match.group(2)}";
      return "--:--";
    } catch (e) {
      return "--:--";
    }
  }

  Future<void> _handleExportExcel(
    List<Map<String, dynamic>> logs,
    String title,
  ) async {
    try {
      if (logs.isEmpty) {
        _showSnackBar("Tidak ada data untuk diekspor", Colors.orange);
        return;
      }
      var excel = excel_lib.Excel.createExcel();
      // Solusi agar file tidak kosong: Ambil sheet pertama yang otomatis dibuat
      String defaultSheet = excel.sheets.keys.first;
      excel.rename(defaultSheet, 'Laporan Presensi');
      var sheet = excel['Laporan Presensi'];

      sheet.appendRow([
        excel_lib.TextCellValue("Nama Lengkap"),
        excel_lib.TextCellValue("Status"),
        excel_lib.TextCellValue("Jam Masuk (WIB)"),
        excel_lib.TextCellValue("Jam Keluar (WIB)"),
        excel_lib.TextCellValue("Jenis Kelamin"),
        excel_lib.TextCellValue("Pendidikan"),
        excel_lib.TextCellValue("Umur"),
      ]);

      for (var log in logs) {
        final u = log['user_profiles'] ?? {};
        sheet.appendRow([
          excel_lib.TextCellValue(u['full_name']?.toString() ?? ""),
          excel_lib.TextCellValue(log['status']?.toString() ?? ""),
          excel_lib.TextCellValue(_formatLocalTime(log['check_in_time'])),
          excel_lib.TextCellValue(_formatLocalTime(log['check_out_time'])),
          excel_lib.TextCellValue(u['jenis_kelamin']?.toString() ?? "-"),
          excel_lib.TextCellValue(u['pendidikan']?.toString() ?? "-"),
          excel_lib.TextCellValue(u['umur']?.toString() ?? "-"),
        ]);
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        "${dir.path}/Laporan_${title.replaceAll(' ', '_')}.xlsx",
      );
      await file.writeAsBytes(excel.save()!);
      await OpenFilex.open(file.path);
    } catch (e) {
      _showSnackBar("Excel Gagal: $e", Colors.red);
    }
  }

  Future<void> _handleExportPdf(
    List<Map<String, dynamic>> logs,
    String title,
  ) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text("LAPORAN ABSENSI: ${title.toUpperCase()}"),
          ),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: [
              'Nama',
              'Status',
              'Masuk',
              'Keluar',
              'Jenis Kelamin',
              'Pendidikan',
            ],
            data: logs.map((l) {
              final u = l['user_profiles'] ?? {};
              return [
                u['full_name'],
                l['status'],
                _formatLocalTime(l['check_in_time']),
                _formatLocalTime(l['check_out_time']),
                u['jenis_kelamin'],
                u['pendidikan'],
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
  }

  // ===========================================================================
  // 2. LOGIKA DATABASE & FILTER PROFIL (Sesuai Struktur Tabel User)
  // ===========================================================================

  Future<List<Map<String, dynamic>>> _fetchFilteredAttendance({
    required String activityId,
    String? gender,
    String? education,
    String? ageRange,
  }) async {
    try {
      // 🛡️ Menggunakan !inner(*) untuk filter join yang akurat
      var query = _supabase
          .from('attendance')
          .select('*, user_profiles!inner(*)')
          .eq('activity_id', activityId);

      if (gender != null)
        query = query.eq('user_profiles.jenis_kelamin', gender);
      if (education != null)
        query = query.eq('user_profiles.pendidikan', education);

      if (ageRange != null) {
        if (ageRange == "< 20") {
          query = query.lt('user_profiles.umur', 20);
        } else if (ageRange == "20-30") {
          query = query
              .gte('user_profiles.umur', 20)
              .lte('user_profiles.umur', 30);
        } else if (ageRange == "> 30") {
          query = query.gt('user_profiles.umur', 30);
        }
      }

      final response = await query.order('check_in_time', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("❌ Error Filter: $e");
      return [];
    }
  }

  // ===========================================================================
  // 3. UI LAYOUT & DIALOG
  // ===========================================================================

  void _showReportPopup(Map<String, dynamic> activity) {
    String? pGender, pEdu, pAge;
    List<Map<String, dynamic>> currentLogs = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setPopupState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            activity['title'] ?? "Laporan",
            style: TextStyle(
              color: _emeraldDark,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChipSmall(
                        "Gender",
                        ["Laki-laki", "Perempuan"],
                        pGender,
                        (v) => setPopupState(() => pGender = v),
                      ),
                      const SizedBox(width: 8),
                      // 🛠️ Menggunakan "SMA/SMK" agar cocok dengan data di Tabel Supabase Anda
                      _filterChipSmall(
                        "Edu",
                        ["SMA/SMK", "D3", "S1", "S2"],
                        pEdu,
                        (v) => setPopupState(() => pEdu = v),
                      ),
                      const SizedBox(width: 8),
                      _filterChipSmall(
                        "Umur",
                        ["< 20", "20-30", "> 30"],
                        pAge,
                        (v) => setPopupState(() => pAge = v),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                Flexible(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: _fetchFilteredAttendance(
                      activityId: activity['id'].toString(),
                      gender: pGender,
                      education: pEdu,
                      ageRange: pAge,
                    ),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting)
                        return const Center(child: CircularProgressIndicator());
                      currentLogs = snap.data ?? [];
                      if (currentLogs.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            "Data tidak ditemukan.\nPastikan data profil staf lengkap.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: currentLogs.length,
                        itemBuilder: (context, i) {
                          final u = currentLogs[i]['user_profiles'] ?? {};
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              u['full_name'] ?? "User",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              "${currentLogs[i]['status']} • ${u['jenis_kelamin'] ?? '-'} • ${u['pendidikan'] ?? '-'} • ${u['umur'] ?? '-'} Thn",
                            ),
                            trailing: Text(
                              "${_formatLocalTime(currentLogs[i]['check_in_time'])} - ${_formatLocalTime(currentLogs[i]['check_out_time'])}",
                              style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                // 🛡️ FIX LAYOUT CRASH: Menggunakan Expanded agar tombol tidak "meledak" lebarnya
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _handleExportPdf(currentLogs, activity['title']),
                        icon: const Icon(
                          Icons.picture_as_pdf,
                          size: 14,
                          color: Colors.white,
                        ),
                        label: const Text(
                          "PDF",
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _handleExportExcel(currentLogs, activity['title']),
                        icon: const Icon(
                          Icons.table_chart,
                          size: 14,
                          color: Colors.white,
                        ),
                        label: const Text(
                          "EXCEL",
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("TUTUP"),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. UI HELPERS & LOGIKA BUAT KEGIATAN
  // ===========================================================================

  Future<void> _openLocationPicker() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (context) => LocationPickerPage(
          initialLatitude: _selectedLatitude,
          initialLongitude: _selectedLongitude,
          initialRadius: _selectedRadius,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _selectedLatitude = result['latitude'];
        _selectedLongitude = result['longitude'];
        _selectedRadius = result['radius'];
        _radiusController.text = result['radius'].toInt().toString();
      });
    }
  }

  Future<void> _saveActivity() async {
    if (_titleController.text.trim().isEmpty) {
      _showSnackBar("Judul wajib diisi!", Colors.orange);
      return;
    }

    // Validate location
    if (_selectedLatitude == null || _selectedLongitude == null) {
      _showSnackBar("Silakan pilih lokasi terlebih dahulu!", Colors.orange);
      return;
    }

    // Validate radius
    final radius = double.tryParse(_radiusController.text.trim());
    if (radius == null || radius <= 0) {
      _showSnackBar("Radius tidak valid!", Colors.orange);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final profile = widget.userProfile;
      final String role = (profile['role'] ?? 'employee')
          .toString()
          .trim()
          .toLowerCase()
          .replaceAll(' ', '_');

      final data = {
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'start_time': _combineDateTime(
          _selectedDate,
          _startTime,
        ).toIso8601String(),
        'late_limit': _combineDateTime(
          _selectedDate,
          _lateTime,
        ).toIso8601String(),
        'end_time': _combineDateTime(_selectedDate, _endTime).toIso8601String(),
        'latitude': _selectedLatitude,
        'longitude': _selectedLongitude,
        'radius_meters': radius.toInt(),
        'created_by': _supabase.auth.currentUser?.id,
        'is_active': true,
        'group_id': role == 'super_admin' ? null : profile['group_id'],
      };

      final res = await _supabase
          .from('activities')
          .insert(data)
          .select()
          .single();
      await _generateAndUploadQr(res['id'].toString());
      _showSnackBar("✅ Kegiatan Berhasil Dibuat!", Colors.green);
      _titleController.clear();
      _descController.clear();
      _radiusController.text = '200';
      setState(() {
        _selectedLatitude = null;
        _selectedLongitude = null;
        _selectedRadius = null;
      });
    } catch (e) {
      _showSnackBar("Gagal: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFFBFBFB),
        appBar: AppBar(
          title: const Text(
            "Manajemen Kegiatan",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          centerTitle: true,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_emeraldDark, _emeraldPrimary]),
            ),
          ),
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            tabs: [
              Tab(text: "Buat"),
              Tab(text: "Riwayat"),
              Tab(text: "Laporan"),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildCreateTab(), _buildHistoryTab(), _buildReportTab()],
        ),
      ),
    );
  }

  // --- SUB-WIDGETS ---
  Widget _buildReportTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _service.fetchActivitiesHistory(widget.userProfile),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final activities = snapshot.data ?? [];
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: activities.length,
          itemBuilder: (context, index) {
            final act = activities[index];
            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: BorderSide(color: Colors.grey.withOpacity(0.1)),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  child: const Icon(
                    Icons.analytics_outlined,
                    color: Colors.blue,
                  ),
                ),
                title: Text(
                  act['title'] ?? "N/A",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  "Klik untuk detail & ekspor laporan",
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () => _showReportPopup(act),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCreateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _buildTextField(
            "Judul Kegiatan",
            _titleController,
            Icons.edit_calendar,
          ),
          const SizedBox(height: 16),
          _buildTextField("Deskripsi", _descController, Icons.description),
          const SizedBox(height: 20),
          _buildDatePicker(),
          const SizedBox(height: 20),
          _buildTimePickers(),
          const SizedBox(height: 20),
          _buildLocationPicker(),
          const SizedBox(height: 20),
          _buildRadiusInput(),
          const SizedBox(height: 40),
          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildLocationPicker() {
    final bool hasLocation =
        _selectedLatitude != null && _selectedLongitude != null;

    return InkWell(
      onTap: _openLocationPicker,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: hasLocation
              ? _emeraldPrimary.withOpacity(0.1)
              : Colors.grey[100],
          border: Border.all(
            color: hasLocation ? _emeraldPrimary : Colors.grey[300]!,
            width: hasLocation ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(
              hasLocation ? Icons.location_on : Icons.location_on_outlined,
              color: hasLocation ? _emeraldPrimary : Colors.grey[600],
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Lokasi Absensi",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: hasLocation ? _emeraldPrimary : Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasLocation
                        ? 'Lat: ${_selectedLatitude!.toStringAsFixed(6)}, Lng: ${_selectedLongitude!.toStringAsFixed(6)}'
                        : 'Klik untuk memilih lokasi di peta',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildRadiusInput() {
    return TextField(
      controller: _radiusController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: "Radius (meter)",
        prefixIcon: const Icon(Icons.radar, color: Color(0xFF2D5A27)),
        suffixText: "m",
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        helperText: "Radius zona absensi (50-1000 meter)",
      ),
    );
  }

  Widget _buildHistoryTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _service.fetchActivitiesHistory(widget.userProfile),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final data = snapshot.data ?? [];
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: data.length,
          itemBuilder: (context, index) => Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: ListTile(
              leading: const Icon(Icons.qr_code_2, color: Colors.black54),
              title: Text(
                data[index]['title'] ?? 'N/A',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.download, color: Colors.blue),
                onPressed: () => _downloadQrPdf(
                  data[index]['title'],
                  data[index]['qr_image_url'] ?? "",
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- UI ATOMS ---
  Widget _filterChipSmall(
    String l,
    List<String> o,
    String? s,
    Function(String?) c,
  ) {
    return PopupMenuButton<String>(
      onSelected: c,
      itemBuilder: (ctx) => o
          .map(
            (e) => PopupMenuItem(
              value: e,
              child: Text(e, style: const TextStyle(fontSize: 12)),
            ),
          )
          .toList(),
      child: Chip(
        label: Text(
          s ?? l,
          style: TextStyle(
            fontSize: 10,
            color: s != null ? Colors.white : Colors.black,
          ),
        ),
        backgroundColor: s != null ? _emeraldPrimary : Colors.grey[200],
      ),
    );
  }

  Widget _buildTextField(String l, TextEditingController c, IconData i) {
    return TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: l,
        prefixIcon: Icon(i, color: _emeraldPrimary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  Widget _buildDatePicker() {
    return ListTile(
      title: const Text("Tanggal"),
      subtitle: Text(DateFormat('dd MMMM yyyy').format(_selectedDate)),
      trailing: const Icon(Icons.calendar_month),
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (d != null) setState(() => _selectedDate = d);
      },
    );
  }

  Widget _buildTimePickers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Jam Kegiatan",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Color(0xFF1B4332),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _timeTile(
                "Mulai",
                _startTime,
                (t) => setState(() => _startTime = t),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _timeTile(
                "Terlambat",
                _lateTime,
                (t) => setState(() => _lateTime = t),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _timeTile(
                "Selesai",
                _endTime,
                (t) => setState(() => _endTime = t),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _timeTile(String l, TimeOfDay t, Function(TimeOfDay) o) {
    return InkWell(
      onTap: () async {
        final time = await showTimePicker(context: context, initialTime: t);
        if (time != null) o(time);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(l, style: const TextStyle(fontSize: 10)),
            Text(
              t.format(context),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() => SizedBox(
    width: double.infinity,
    height: 55,
    child: ElevatedButton(
      onPressed: _isSaving ? null : _saveActivity,
      style: ElevatedButton.styleFrom(
        backgroundColor: _emeraldPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: _isSaving
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
              "SIMPAN KEGIATAN",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
    ),
  );

  DateTime _combineDateTime(DateTime d, TimeOfDay t) =>
      DateTime(d.year, d.month, d.day, t.hour, t.minute);
  void _showSnackBar(String m, Color c) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: c,
          behavior: SnackBarBehavior.floating,
        ),
      );

  Future<void> _generateAndUploadQr(String activityId) async {
    try {
      final painter = QrPainter(
        data: activityId,
        version: QrVersions.auto,
        gapless: true,
        color: Colors.black,
        emptyColor: Colors.white,
      );
      final picData = await painter.toImageData(1024);
      final Uint8List qrBytes = picData!.buffer.asUint8List();
      await _supabase.storage
          .from('qr_codes')
          .uploadBinary(
            "qr_$activityId.png",
            qrBytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: true,
            ),
          );
      final publicUrl = _supabase.storage
          .from('qr_codes')
          .getPublicUrl("qr_$activityId.png");
      await _supabase
          .from('activities')
          .update({'qr_image_url': publicUrl})
          .eq('id', activityId);
    } catch (e) {
      debugPrint("QR Error: $e");
    }
  }

  Future<void> _downloadQrPdf(String? title, String qrUrl) async {
    if (qrUrl.isEmpty) return;
    try {
      final doc = pw.Document();
      final netImage = await networkImage(qrUrl);
      doc.addPage(
        pw.Page(
          build: (pw.Context context) => pw.Center(
            child: pw.Column(
              children: [
                pw.Text("SMART ATTENDANCE"),
                pw.SizedBox(height: 20),
                pw.Text(
                  title?.toUpperCase() ?? "QR",
                  style: pw.TextStyle(
                    fontSize: 26,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 40),
                pw.Container(
                  width: 300,
                  height: 300,
                  child: pw.Image(netImage),
                ),
              ],
            ),
          ),
        ),
      );
      await Printing.sharePdf(bytes: await doc.save(), filename: 'QR.pdf');
    } catch (e) {
      debugPrint("PDF Error: $e");
    }
  }
}
