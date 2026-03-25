import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/service_locator.dart';

class SaReportsPage extends StatefulWidget {
  const SaReportsPage({super.key});

  @override
  State<SaReportsPage> createState() => _SaReportsPageState();
}

class _SaReportsPageState extends State<SaReportsPage> {
  final AttendanceService _attendanceService = AttendanceService();
  final _exportService = ServiceLocator.instance.exportService;

  DateTime _selectedDate = DateTime.now();
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = true;

  // --- TEMA WARNA SOFT CURVY EMERALD ---
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _emeraldDark = const Color(0xFF1B4332);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    // Mengambil data dengan range waktu yang sudah sinkron (WIB ke UTC)
    final data = await _attendanceService.fetchReportsByRole(
      selectedDate: _selectedDate,
    );

    if (mounted) {
      setState(() {
        _reports = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(_selectedDate);

    return Scaffold(
      backgroundColor: _creamBg,
      body: Column(
        children: [
          _buildHeader(dateStr),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(color: _emeraldPrimary),
                  )
                : _reports.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _refreshData,
                    color: _emeraldPrimary,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: _reports.length,
                      itemBuilder: (context, index) =>
                          _buildReportCard(_reports[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // UI COMPONENTS
  // ===========================================================================

  Widget _buildHeader(String dateStr) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_emeraldDark, _emeraldPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "LAPORAN HARIAN",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: _showDatePick,
                icon: const Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _exportButton(
                "Excel",
                Icons.table_chart_rounded,
                () => _exportService.exportToExcel(
                  _reports,
                  "Laporan_${DateFormat('yyyyMMdd').format(_selectedDate)}",
                ),
              ),
              const SizedBox(width: 12),
              _exportButton(
                "PDF",
                Icons.picture_as_pdf_rounded,
                () => _exportService.exportToPdf(
                  _reports,
                  "Laporan Harian $dateStr",
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exportButton(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: _emeraldDark),
        label: Text(
          label,
          style: TextStyle(
            color: _emeraldDark,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> item) {
    final String name = item['user_profiles']?['full_name'] ?? 'Staff';
    final String activity = item['activities']?['title'] ?? 'Presensi';
    final String status = item['status']?.toString().toUpperCase() ?? 'PRESENT';

    // 🛡️ SEKARANG AMAN: Memanggil fungsi yang baru kita tambahkan di Service
    final String timeIn = _exportService.formatLocalTime(item['check_in_time']);
    final String timeOut = _exportService.formatLocalTime(
      item['check_out_time'],
    );

    Color statusColor = _emeraldPrimary;
    if (status == 'LATE') statusColor = Colors.orange[800]!;
    if (status == 'ABSENT' || status == 'ALPHA') statusColor = Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: _emeraldPrimary.withOpacity(0.1),
          child: Text(
            name.isNotEmpty ? name[0] : "?",
            style: TextStyle(
              color: _emeraldPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity,
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 12,
                  color: _emeraldPrimary,
                ),
                const SizedBox(width: 4),
                Text(
                  "$timeIn - $timeOut",
                  style: TextStyle(
                    color: _emeraldPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: statusColor,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDatePick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: ColorScheme.light(primary: _emeraldPrimary)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _refreshData();
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            size: 80,
            color: Colors.grey[200],
          ),
          const SizedBox(height: 16),
          Text(
            "Tidak ada data presensi di tanggal ini",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
