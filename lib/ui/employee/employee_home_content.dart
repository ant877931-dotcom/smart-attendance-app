import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// --- CORE & UI ---
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/ui/employee/leave_request_page.dart';
import 'package:smart_attendance/ui/common/scanner_screen.dart';

class EmployeeHomeContent extends StatefulWidget {
  const EmployeeHomeContent({super.key});

  @override
  State<EmployeeHomeContent> createState() => _EmployeeHomeContentState();
}

class _EmployeeHomeContentState extends State<EmployeeHomeContent> {
  final AttendanceService _service = AttendanceService();
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;
  String _userName = "User";
  String _unitName = "-";
  String _userRoleLabel = "Karyawan";

  Map<String, List<Map<String, dynamic>>> _activities = {
    'global': [],
    'my_group': [],
    'others': [],
  };

  String _selectedCategory = 'my_group';
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await initializeDateFormatting('id_ID', null);
    await _loadUserProfile();
    await _loadActivities();
  }

  // ===========================================================================
  // 🕒 FIX JAM: MENGAMBIL WAKTU MURNI (STRICT LOCAL)
  // ===========================================================================
  DateTime _parseDateTimeFixed(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return DateTime.now();
    try {
      // 🛡️ Menghapus informasi offset (+00 atau Z) agar jam tidak bertambah 7 jam
      // Database: 2026-02-02 08:00:00+00 -> Diambil: 2026-02-02 08:00:00
      String clean = dateStr.split('+')[0].split('Z')[0].replaceFirst(' ', 'T');
      return DateTime.parse(clean);
    } catch (e) {
      return DateTime.now();
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final data = await _supabase
          .from('user_profiles')
          .select(
            '*, groups(group_name), teams(team_name), sub_teams(sub_team_name)',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (mounted && data != null) {
        setState(() {
          // 🛡️ Proteksi Null agar tidak crash
          _userName = (data['full_name'] ?? "User").toString();
          _userRoleLabel = _translateRole(
            (data['role'] ?? 'employee').toString(),
          );
          _unitName =
              (data['sub_teams']?['sub_team_name'] ??
                      data['teams']?['team_name'] ??
                      data['groups']?['group_name'] ??
                      "Pusat")
                  .toString();
        });
      }
    } catch (e) {
      debugPrint("Error load profile: $e");
    }
  }

  Future<void> _loadActivities() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await _service.fetchCategorizedActivities();
      if (mounted) {
        setState(() {
          _activities = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // 📸 LOGIKA ABSENSI (CHECK-IN)
  // ===========================================================================
  Future<void> _handleCheckIn(Map<String, dynamic> activity) async {
    // 1. Cek Layanan GPS
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnackBar("Mohon aktifkan GPS perangkat Anda!", Colors.orange);
      return;
    }

    // 2. Buka Scanner
    if (mounted) {
      final bool? result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ScannerScreen(activity: activity),
        ),
      );

      // Refresh data jika absensi berhasil
      if (result == true) {
        _loadActivities();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      body: Column(
        children: [
          _buildHeader(),
          _buildCategorySelector(),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(color: _emeraldPrimary),
                  )
                : _buildContentBody(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // ⭐ DESAIN BARU: CATEGORY SELECTOR (PIL ANIMASI)
  // ===========================================================================
  Widget _buildCategorySelector() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            _categoryItem("Unit Saya", 'my_group'),
            const SizedBox(width: 12),
            _categoryItem("Global", 'global'),
            const SizedBox(width: 12),
            _categoryItem("Lainnya", 'others'),
          ],
        ),
      ),
    );
  }

  Widget _categoryItem(String label, String key) {
    bool isActive = _selectedCategory == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? _emeraldPrimary : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isActive ? Colors.transparent : Colors.grey.shade300,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: _emeraldPrimary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey.shade600,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // UI COMPONENTS: ACTIVITY CARD & HEADER
  // ===========================================================================
  Widget _buildContentBody() {
    final list = _activities[_selectedCategory] ?? [];
    if (list.isEmpty) return _buildEmptyState();
    return RefreshIndicator(
      onRefresh: _loadActivities,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: list.length,
        itemBuilder: (context, index) => _buildActivityCard(list[index]),
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> item) {
    // 🕒 Menggunakan helper fixed jam agar sinkron dengan database
    final DateTime startTime = _parseDateTimeFixed(
      item['start_time']?.toString(),
    );
    final DateTime endTime = _parseDateTimeFixed(item['end_time']?.toString());
    final DateTime now = DateTime.now();

    bool isUpcoming = now.isBefore(startTime);
    bool isExpired = now.isAfter(endTime);

    Color statusColor = Colors.green;
    String statusText = "AKTIF";
    if (isUpcoming) {
      statusColor = Colors.orange;
      statusText = "AKAN DATANG";
    } else if (isExpired) {
      statusColor = Colors.grey;
      statusText = "BERAKHIR";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(20),
            title: Text(
              (item['title'] ?? "Kegiatan").toString(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: _emeraldPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "${DateFormat('HH:mm').format(startTime)} - ${DateFormat('HH:mm').format(endTime)} WIB",
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _statusBadge(statusText, statusColor),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isExpired
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LeaveRequestPage(initialActivity: item),
                            ),
                          ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Izin / Sakit"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (isUpcoming || isExpired)
                        ? null
                        : () => _handleCheckIn(item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _emeraldPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "Absen",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: _emeraldPrimary.withOpacity(0.1),
            child: Text(
              _userName.isNotEmpty ? _userName[0].toUpperCase() : "?",
              style: TextStyle(
                color: _emeraldPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Halo, $_userName",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "$_userRoleLabel • $_unitName",
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
          _buildDateChip(),
        ],
      ),
    );
  }

  Widget _buildDateChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _emeraldPrimary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            DateFormat('dd').format(DateTime.now()),
            style: TextStyle(
              color: _emeraldPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            DateFormat('MMM').format(DateTime.now()).toUpperCase(),
            style: TextStyle(
              color: _emeraldPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _translateRole(String role) {
    switch (role) {
      case 'super_admin':
        return 'Super Admin';
      case 'group_head':
        return 'Kepala Divisi';
      case 'team_lead':
        return 'Kepala Tim';
      default:
        return 'Karyawan';
    }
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
      child: Text(
        "Tidak ada kegiatan aktif saat ini.",
        style: TextStyle(color: Colors.grey[400]),
      ),
    );
  }
}
