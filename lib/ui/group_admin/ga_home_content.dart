import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/models/attendance_model.dart';
import 'package:smart_attendance/ui/super_admin/components/attendance_line_chart.dart';

class GaHomeContent extends StatefulWidget {
  // Kita tetap simpan groupId untuk kompatibilitas,
  // tapi logika scoping akan ditangani oleh AttendanceService berdasarkan user login.
  final String groupId;
  const GaHomeContent({super.key, required this.groupId});

  @override
  State<GaHomeContent> createState() => _GaHomeContentState();
}

class _GaHomeContentState extends State<GaHomeContent> {
  final AttendanceService _service = AttendanceService();

  // Menggunakan Map untuk summary agar lebih fleksibel dengan hierarki baru
  late Future<Map<String, int>> _summaryFuture;
  late Future<List<AttendanceTrend>> _trendFuture;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      // Menggunakan fungsi fetchDashboardSummary yang sudah mendukung 4-level hierarchy
      _summaryFuture = _service.fetchDashboardSummary();
      _trendFuture = _service.fetchWeeklyTrend();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _creamBg,
      child: RefreshIndicator(
        onRefresh: () async => _refreshData(),
        color: _emeraldPrimary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("RINGKASAN UNIT"),
              const SizedBox(height: 16),
              _buildSummary(),

              const SizedBox(height: 32),
              _buildSectionTitle("TREN KEHADIRAN MINGGU INI"),
              const SizedBox(height: 16),
              _buildChartCard(),

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: Colors.grey[400],
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildSummary() {
    return FutureBuilder<Map<String, int>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40.0),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildEmptyCard("Gagal memuat ringkasan data");
        }

        final stats = snapshot.data!;

        // Membangun grid statistik secara dinamis
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _statCard("late", stats['late'] ?? 0),
            _statCard("missing", stats['missing'] ?? 0),
          ],
        );
      },
    );
  }

  Widget _buildChartCard() {
    return Container(
      height: 250,
      padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: FutureBuilder<List<AttendanceTrend>>(
        future: _trendFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada data tren unit"));
          }
          // Memastikan komponen chart menerima data trend yang valid
          return AttendanceLineChart(trendData: snapshot.data!);
        },
      ),
    );
  }

  Widget _statCard(String status, int count) {
    Color color;
    String label;
    IconData icon;

    // Mapping Status ke UI Emerald
    switch (status.toLowerCase()) {
      case 'late':
        color = Colors.orange;
        label = "TERLAMBAT";
        icon = Icons.timer_rounded;
        break;
      case 'missing':
        color = Colors.redAccent;
        label = "TIDAK ABSEN";
        icon = Icons.person_off_rounded;
        break;
      default:
        color = _emeraldPrimary;
        label = "HADIR";
        icon = Icons.check_circle_rounded;
    }

    return Container(
      width: (MediaQuery.of(context).size.width / 2) - 30,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 12),
          Text(
            count.toString(),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 9,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Icon(Icons.analytics_outlined, color: Colors.grey[200], size: 48),
          const SizedBox(height: 12),
          Text(msg, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
        ],
      ),
    );
  }
}
