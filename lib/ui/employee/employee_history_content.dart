import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/report_service.dart';

class EmployeeHistoryContent extends StatefulWidget {
  const EmployeeHistoryContent({super.key});

  @override
  State<EmployeeHistoryContent> createState() => _EmployeeHistoryContentState();
}

class _EmployeeHistoryContentState extends State<EmployeeHistoryContent> {
  final AttendanceService _service = AttendanceService();
  final ReportService _reportService = ReportService();

  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;

  // Ringkasan Performa
  int _totalHadir = 0;
  int _totalTelat = 0;
  int _totalIzin = 0;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      // Fetch otomatis berdasarkan role user yang sedang login
      final data = await _service.fetchReportsByRole(
        selectedDate: DateTime.now(),
      );

      if (mounted) {
        setState(() {
          _history = data;
          _totalHadir = data.where((e) => e['status'] == 'hadir').length;
          _totalTelat = data
              .where((e) => e['status'] == 'terlambat' || e['status'] == 'late')
              .length;
          _totalIzin = data
              .where((e) => e['status'] == 'izin' || e['status'] == 'leave')
              .length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleExport(bool isPdf) async {
    if (_history.isEmpty) {
      _showSnackBar("Tidak ada data untuk diekspor", Colors.orange);
      return;
    }

    if (isPdf) {
      await _reportService.exportToPdf(_history);
    } else {
      await _reportService.exportToExcel(_history, "Riwayat_Presensi_Saya");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : RefreshIndicator(
              onRefresh: _loadHistory,
              color: _emeraldPrimary,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // --- SUMMARY CARD (DARK EMERALD) ---
                  _buildSummaryCard(),
                  const SizedBox(height: 24),

                  // --- ACTION BUTTONS (EXPORT) ---
                  _buildExportActions(),
                  const SizedBox(height: 32),

                  const Text(
                    "Catatan Kehadiran",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 16),

                  _history.isEmpty ? _buildEmptyState() : _buildHistoryList(),
                ],
              ),
            ),
    );
  }

  // --- WIDGET COMPONENTS ---

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _emeraldPrimary,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _emeraldPrimary.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem(
            "Hadir",
            _totalHadir.toString(),
            Icons.check_circle_outline,
          ),
          _statItem("Telat", _totalTelat.toString(), Icons.access_time_rounded),
          _statItem("Izin", _totalIzin.toString(), Icons.assignment_outlined),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildExportActions() {
    return Row(
      children: [
        Expanded(
          child: _actionButton(
            "Cetak PDF",
            Icons.picture_as_pdf_rounded,
            Colors.redAccent,
            () => _handleExport(true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _actionButton(
            "Excel",
            Icons.table_chart_rounded,
            Colors.green,
            () => _handleExport(false),
          ),
        ),
      ],
    );
  }

  Widget _actionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList() {
    return Column(
      children: _history.map((item) {
        final time = DateTime.parse(item['check_in_time']).toLocal();
        final status = item['status'] ?? 'hadir';

        Color accentColor = _emeraldPrimary;
        String label = "TEPAT WAKTU";
        if (status == 'terlambat' || status == 'late') {
          accentColor = Colors.orange[800]!;
          label = "TERLAMBAT";
        } else if (status == 'izin' || status == 'leave') {
          accentColor = Colors.blue[700]!;
          label = "IZIN";
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(width: 6, color: accentColor),
                  Expanded(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      title: Text(
                        item['activities']?['title'] ?? 'Kegiatan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(time),
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            DateFormat('HH:mm').format(time),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            label,
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.history_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "Belum ada riwayat absensi",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
