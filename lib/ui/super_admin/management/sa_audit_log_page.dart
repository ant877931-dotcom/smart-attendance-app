import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:intl/intl.dart';

class SaAuditLogPage extends StatefulWidget {
  const SaAuditLogPage({super.key});

  @override
  State<SaAuditLogPage> createState() => _SaAuditLogPageState();
}

class _SaAuditLogPageState extends State<SaAuditLogPage> {
  final AttendanceService _attendanceService = AttendanceService();

  // Konfigurasi Pagination
  static const int _pageSize = 15;
  int _currentPage = 0;
  bool _isLoading = false;
  List<Map<String, dynamic>> _attendanceLogs = [];
  bool _hasMoreData = true;

  // Warna Tema Emerald
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _loadAttendanceData(0);
  }

  Future<void> _loadAttendanceData(int page) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final int offset = page * _pageSize;
      final List<Map<String, dynamic>> newData = await _attendanceService
          .fetchAllLogs(limit: _pageSize, offset: offset);

      setState(() {
        if (page == 0) {
          _attendanceLogs = newData;
        } else {
          _attendanceLogs.addAll(newData);
        }
        _currentPage = page;
        _hasMoreData = newData.length == _pageSize;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat log: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.redAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      appBar: AppBar(
        title: const Text(
          'Audit Log Presensi',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1.0),
        ),
      ),
      body: Column(
        children: [
          if (_isLoading && _attendanceLogs.isEmpty)
            LinearProgressIndicator(
              color: _emeraldPrimary,
              backgroundColor: _emeraldPrimary.withOpacity(0.1),
            ),

          Expanded(
            child: RefreshIndicator(
              color: _emeraldPrimary,
              onRefresh: () => _loadAttendanceData(0),
              child: _attendanceLogs.isEmpty && !_isLoading
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: _attendanceLogs.length,
                      itemBuilder: (context, index) {
                        return _buildAuditCard(_attendanceLogs[index]);
                      },
                    ),
            ),
          ),

          // Navigasi Halaman Curvy
          _buildPaginationControls(),
        ],
      ),
    );
  }

  // --- WIDGET AUDIT CARD (RADIUS 24) ---
  Widget _buildAuditCard(Map<String, dynamic> log) {
    final checkInTime = DateTime.parse(log['check_in_time']).toLocal();
    final formattedDate = DateFormat('EEE, dd MMM yyyy').format(checkInTime);
    final formattedTime = DateFormat('HH:mm').format(checkInTime);

    final String status = log['status']?.toString().toLowerCase() ?? 'present';

    Color accentColor;
    IconData statusIcon;
    String statusLabel;

    if (status == 'late' || status == 'terlambat') {
      accentColor = Colors.orange[800]!;
      statusIcon = Icons.timer_rounded;
      statusLabel = "TERLAMBAT";
    } else if (status == 'izin' || status == 'leave') {
      accentColor = Colors.blue[700]!;
      statusIcon = Icons.assignment_rounded;
      statusLabel = "IZIN";
    } else {
      accentColor = _emeraldPrimary;
      statusIcon = Icons.check_circle_rounded;
      statusLabel = "TEPAT WAKTU";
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
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 6, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log['user_profiles']?['full_name'] ?? 'Anonim',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Unit: ${log['user_profiles']?['groups']?['group_name'] ?? '-'}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _statusBadge(statusLabel, accentColor, statusIcon),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formattedTime,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // --- PAGINATION CONTROLS (SOFT CURVY) ---
  Widget _buildPaginationControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavButton(
            icon: Icons.arrow_back_ios_new_rounded,
            isActive: _currentPage > 0 && !_isLoading,
            onPressed: () => _loadAttendanceData(_currentPage - 1),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: _emeraldPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              "Halaman ${_currentPage + 1}",
              style: TextStyle(
                color: _emeraldPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _buildNavButton(
            icon: Icons.arrow_forward_ios_rounded,
            isActive: _hasMoreData && !_isLoading,
            onPressed: () => _loadAttendanceData(_currentPage + 1),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: isActive ? onPressed : null,
      icon: Icon(icon, size: 18),
      color: _emeraldPrimary,
      disabledColor: Colors.grey[300],
      style: IconButton.styleFrom(
        backgroundColor: isActive
            ? _emeraldPrimary.withOpacity(0.05)
            : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 80,
            color: Colors.grey[200],
          ),
          const SizedBox(height: 16),
          Text(
            "Tidak ada log presensi ditemukan",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
