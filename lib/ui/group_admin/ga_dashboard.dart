import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:smart_attendance/ui/common/scanner_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

// --- UI IMPORTS ---
import 'package:smart_attendance/ui/common/activity_manage_page.dart';
import 'package:smart_attendance/ui/common/notification_bell.dart';
import 'package:smart_attendance/ui/common/leave_approval_page.dart';
import 'package:smart_attendance/ui/common/profile_screen.dart';
import 'package:smart_attendance/ui/common/token_generator_sheet.dart';
import 'package:smart_attendance/ui/common/unit_management_page.dart';
import 'package:smart_attendance/ui/common/ai_chat_widget.dart';

class GroupAdminDashboard extends StatefulWidget {
  const GroupAdminDashboard({super.key});

  @override
  State<GroupAdminDashboard> createState() => _GroupAdminDashboardState();
}

class _GroupAdminDashboardState extends State<GroupAdminDashboard> {
  final AttendanceService _service = AttendanceService();
  final _orgService = ServiceLocator.instance.organizationService;
  final _exportService = ServiceLocator.instance.exportService;
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;
  String _unitLabel = "Unit";
  String _unitName = "Memuat...";
  Map<String, dynamic>? _userProfile;

  Map<String, int> _stats = {'late': 0, 'missing': 0};
  List<AttendanceTrend> _weeklyTrend = [];
  List<Map<String, dynamic>> _membersList = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // ===========================================================================
  // 1. LOGIKA DATA & SCOPING (PROTEKSI NULL)
  // ===========================================================================

  Future<void> _loadDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final profile = await _service.fetchUserProfileWithHierarchy(user.id);

      if (profile != null) {
        _userProfile = profile;
        _determineUnitInfo(profile);
      }

      final stats = await _service.fetchDashboardSummary();
      final trends = await _service.fetchWeeklyTrend();
      final members = await _orgService.fetchAllRegisteredUsers();

      if (mounted) {
        setState(() {
          _stats = stats;
          _weeklyTrend = trends;
          _membersList = members;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Error Load GA Dashboard: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _determineUnitInfo(Map<String, dynamic> profile) {
    final String role = (profile['role'] ?? 'employee')
        .toString()
        .toLowerCase();

    if (role == 'sub_team_lead') {
      _unitLabel = "Sub-Tim";
      _unitName = profile['sub_teams']?['sub_team_name'] ?? "Pusat";
    } else if (role == 'team_lead' || role == 'team_head') {
      _unitLabel = "Tim";
      _unitName = profile['teams']?['team_name'] ?? "Pusat";
    } else if (role == 'super_admin') {
      _unitLabel = "Global";
      _unitName = "Seluruh Unit Perusahaan";
    } else if (role == 'division_head' || role == 'group_head') {
      _unitLabel = "Divisi";
      _unitName = profile['groups']?['group_name'] ?? "Divisi Utama";
    }
  }

  // ===========================================================================
  // 2. FEATURE: DOWNLOAD & FILTER DATA ANGGOTA (POP-UP)
  // ===========================================================================

  void _showUserReportPopup() {
    String? fGender, fEdu, fAge;
    List<Map<String, dynamic>> currentFilteredUsers = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setPopupState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            "${AppLocalizations.of(context)!.memberList} $_unitLabel",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChipSmall(
                        "Gender",
                        ["Laki-laki", "Perempuan"],
                        fGender,
                        (v) => setPopupState(() => fGender = v),
                      ),
                      const SizedBox(width: 8),
                      _filterChipSmall(
                        "Edu",
                        ["SMA/SMK", "D3", "S1", "S2"],
                        fEdu,
                        (v) => setPopupState(() => fEdu = v),
                      ),
                      const SizedBox(width: 8),
                      _filterChipSmall(
                        "Umur",
                        ["< 20", "20-30", "> 30"],
                        fAge,
                        (v) => setPopupState(() => fAge = v),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                // Daftar Anggota Berdasarkan Hierarki
                Flexible(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: _orgService.fetchUserProfilesByHierarchy(
                      leaderProfile: _userProfile ?? {},
                      gender: fGender,
                      education: fEdu,
                      ageRange: fAge,
                    ),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting)
                        return const Center(child: CircularProgressIndicator());
                      currentFilteredUsers = snap.data ?? [];
                      if (currentFilteredUsers.isEmpty)
                        return const Text(
                          "Data tidak ditemukan.",
                          style: TextStyle(fontSize: 12),
                        );

                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: currentFilteredUsers.length,
                        itemBuilder: (context, i) {
                          final u = currentFilteredUsers[i];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              u['full_name'] ?? "-",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              "${u['jenis_kelamin'] ?? '-'} • ${u['pendidikan'] ?? '-'} • ${u['umur'] ?? '-'} Thn",
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                // Tombol Ekspor Excel
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _exportService.exportUserProfilesToExcel(
                      currentFilteredUsers,
                    ),
                    icon: const Icon(
                      Icons.file_download_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      AppLocalizations.of(context)!.downloadExcel,
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.close),
            ),
          ],
        ),
      ),
    );
  }

  // Helper Chip untuk Pop-up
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
        backgroundColor: s != null
            ? AppColors.emeraldPrimary
            : Colors.grey[200],
      ),
    );
  }

  // ===========================================================================
  // 3. LOGIKA AI & UI BUILDERS
  // ===========================================================================

  void _showAiAssistant() {
    if (_userProfile == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: AiChatWidget(userProfile: _userProfile!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAiAssistant,
        backgroundColor: AppColors.emeraldPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildQuickStats(),
                    _buildMenuGrid(),
                    _buildTrendSection(),
                    _buildMemberSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildMenuGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          _menuTile(
            Icons.camera_alt_rounded,
            AppLocalizations.of(context)!.myAttendance,
            AppLocalizations.of(context)!.scanQrForAttendance,
            Colors.redAccent,
            () async {
              final activities = await _service.fetchActivities();
              if (activities.isNotEmpty) {
                if (mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ScannerScreen(activity: activities.first),
                    ),
                  );
                }
              } else {
                _showSnackBar(
                  AppLocalizations.of(context)!.noActivitiesCreated,
                  Colors.orange,
                );
              }
            },
          ),
          const SizedBox(height: 12),
          // --- MENU BARU: DATA ANGGOTA ---
          _menuTile(
            Icons.contact_mail_rounded,
            AppLocalizations.of(context)!.membersData,
            AppLocalizations.of(context)!.downloadProfileAndFilter,
            Colors.indigo,
            _showUserReportPopup,
          ),
          const SizedBox(height: 12),
          _menuTile(
            Icons.account_tree_rounded,
            AppLocalizations.of(context)!.organizationStructure,
            AppLocalizations.of(context)!.manageTeams,
            Colors.blue,
            () {
              if (_userProfile != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        UnitManagementPage(userProfile: _userProfile!),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          _menuTile(
            Icons.person_add_rounded,
            AppLocalizations.of(context)!.inviteMembers,
            AppLocalizations.of(context)!.createRegistrationToken,
            Colors.orange,
            () {
              if (_userProfile != null) {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) =>
                      TokenGeneratorSheet(userProfile: _userProfile!),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          _menuTile(
            Icons.history_rounded,
            AppLocalizations.of(context)!.tokenHistory,
            AppLocalizations.of(context)!.viewTokenHistory,
            Colors.teal,
            _showTokenHistoryPopup,
          ),
          const SizedBox(height: 12),
          _menuTile(
            Icons.qr_code_2_rounded,
            AppLocalizations.of(context)!.manageActivities,
            AppLocalizations.of(context)!.attendanceAndQr,
            AppColors.emeraldPrimary,
            () {
              if (_userProfile != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ActivityManagePage(userProfile: _userProfile!),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          _menuTile(
            Icons.fact_check_rounded,
            AppLocalizations.of(context)!.leaveApproval,
            AppLocalizations.of(context)!.leaveAndSick,
            Colors.purple,
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LeaveApprovalPage()),
            ),
          ),
        ],
      ),
    );
  }

  // --- UI COMPONENTS TETAP SAMA ---
  Widget _buildHeader() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppColors.emeraldDark, AppColors.emeraldPrimary],
      ),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${AppLocalizations.of(context)!.management} ${_unitLabel.toString()}",
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _unitName.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Row(
          children: [
            const NotificationBell(iconColor: Colors.white),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
              child: const CircleAvatar(
                backgroundColor: Colors.white24,
                child: Icon(Icons.person, color: Colors.white),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  Widget _buildQuickStats() => Padding(
    padding: const EdgeInsets.all(24),
    child: Row(
      children: [
        _statBox(
          AppLocalizations.of(context)!.members,
          _membersList.length.toString(),
          Colors.blue,
        ),
        const SizedBox(width: 12),
        _statBox(
          AppLocalizations.of(context)!.late,
          (_stats['late'] ?? 0).toString(),
          Colors.orange,
        ),
        const SizedBox(width: 12),
        _statBox(
          AppLocalizations.of(context)!.noShow,
          (_stats['missing'] ?? 0).toString(),
          Colors.redAccent,
        ),
      ],
    ),
  );
  Widget _statBox(String l, String v, Color c) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Text(
            v,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
        ],
      ),
    ),
  );
  Widget _menuTile(IconData i, String t, String s, Color c, VoidCallback o) =>
      InkWell(
        onTap: o,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(i, color: c, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      s,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
            ],
          ),
        ),
      );
  Widget _buildTrendSection() => Container(
    height: 220,
    margin: const EdgeInsets.all(24),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.attendanceTrend,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: WeeklyGroupChart(
            data: _weeklyTrend,
            primaryColor: AppColors.emeraldPrimary,
          ),
        ),
      ],
    ),
  );
  Widget _buildMemberSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Text(
          AppLocalizations.of(context)!.unitMembers,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
      ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _membersList.length,
        itemBuilder: (context, index) {
          final m = _membersList[index];
          final String name = (m['full_name'] ?? "Karyawan").toString();
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: CircleAvatar(
                child: Text(name.isNotEmpty ? name[0] : "?"),
              ),
              title: Text(
                name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                (m['role'] ?? 'USER').toString().toUpperCase(),
                style: const TextStyle(fontSize: 9),
              ),
            ),
          );
        },
      ),
    ],
  );
  void _showTokenHistoryPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          AppLocalizations.of(context)!.tokenHistory,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 350,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _service.fetchRegistrationTokens(
              _supabase.auth.currentUser!.id,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.isEmpty)
                return Center(
                  child: Text(AppLocalizations.of(context)!.noHistory),
                );
              return ListView.builder(
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final t = snapshot.data![index];
                  final String tokenCode = (t['token'] ?? "N/A").toString();
                  final String teamName =
                      t['teams']?['team_name']?.toString() ?? "Pusat";
                  return ListTile(
                    title: Text(
                      tokenCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D5A27),
                      ),
                    ),
                    subtitle: Text(
                      "${t['role'].toString().toUpperCase()} • $teamName",
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy, size: 16),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: tokenCode));
                        _showSnackBar(
                          "📋 Token $tokenCode ${AppLocalizations.of(context)!.copied}",
                          AppColors.emeraldPrimary,
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String m, Color c) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m),
        backgroundColor: c,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// --- KOMPONEN CHART ---
class WeeklyGroupChart extends StatelessWidget {
  final List<AttendanceTrend> data;
  final Color primaryColor;
  const WeeklyGroupChart({
    required this.data,
    required this.primaryColor,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty)
      return Center(
        child: Text(
          AppLocalizations.of(context)!.noTrendData,
          style: const TextStyle(fontSize: 10),
        ),
      );
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value.count.toDouble()))
                .toList(),
            isCurved: true,
            color: primaryColor,
            barWidth: 4,
            belowBarData: BarAreaData(
              show: true,
              color: primaryColor.withOpacity(0.1),
            ),
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}
