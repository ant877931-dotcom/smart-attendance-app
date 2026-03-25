import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/models/attendance_model.dart'; // 🛡️ Import Model

class RecapScreen extends StatefulWidget {
  const RecapScreen({super.key});

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  bool _isLoading = true;
  List<AttendanceModel> _attendanceHistory = []; // 🛡️ Gunakan Model

  int _totalHadir = 0;
  int _totalTelat = 0;
  int _totalIzin = 0;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await initializeDateFormatting('id_ID', null);
    await _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // 🛡️ Query dengan Join Profile & Activities
      final data = await _supabase
          .from('attendance')
          .select('*, user_profiles(full_name), activities(title)')
          .eq('user_id', user.id)
          .order('check_in_time', ascending: false);

      if (mounted) {
        // 🛡️ Transformasi Map ke List of Model secara aman
        final List<AttendanceModel> history = (data as List)
            .map((item) => AttendanceModel.fromJson(item))
            .toList();

        int hadir = 0;
        int telat = 0;
        int izin = 0;

        for (var item in history) {
          final s = item.status.toLowerCase();
          if (s == 'late' || s == 'terlambat') {
            telat++;
          } else if (s == 'izin' || s == 'leave' || s == 'sick') {
            izin++;
          } else {
            hadir++;
          }
        }

        setState(() {
          _attendanceHistory = history;
          _totalHadir = hadir;
          _totalTelat = telat;
          _totalIzin = izin;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Error Recap: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      appBar: AppBar(
        title: const Text(
          "Rekap Presensi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : _attendanceHistory.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              color: _emeraldPrimary,
              onRefresh: _fetchHistory,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _buildSummarySection(),
                  const SizedBox(height: 32),
                  const Text(
                    "Riwayat Aktivitas",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  // 🛡️ Render data menggunakan Model
                  ..._attendanceHistory
                      .map((item) => _buildHistoryCard(item))
                      .toList(),
                ],
              ),
            ),
    );
  }

  Widget _buildSummarySection() {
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
          _buildStatItem(
            "Hadir",
            _totalHadir.toString(),
            Icons.check_circle_outline,
          ),
          _buildStatItem("Telat", _totalTelat.toString(), Icons.timer_outlined),
          _buildStatItem("Izin", _totalIzin.toString(), Icons.mail_outline),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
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
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(AttendanceModel item) {
    // 🛡️ Logika warna & status lebih rapi dengan data dari Model
    final String status = item.status.toLowerCase();

    Color accentColor;
    String statusText;

    if (status == 'late' || status == 'terlambat') {
      accentColor = Colors.orange[800]!;
      statusText = "TERLAMBAT";
    } else if (status == 'izin' || status == 'leave' || status == 'sick') {
      accentColor = Colors.blue[700]!;
      statusText = "IZIN / SAKIT";
    } else {
      accentColor = _emeraldPrimary;
      statusText = "TEPAT WAKTU";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 6,
              color: accentColor,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  bottomLeft: Radius.circular(24),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.fullName ??
                                "Kegiatan", // 🛡️ Gunakan data join
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat(
                              'EEEE, d MMMM yyyy',
                              'id_ID',
                            ).format(item.checkInTime),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat('HH:mm').format(item.checkInTime),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "Belum ada riwayat presensi",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
