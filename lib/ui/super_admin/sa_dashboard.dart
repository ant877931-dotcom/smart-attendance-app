import 'package:flutter/material.dart';
import 'package:smart_attendance/ui/common/activity_manage_page.dart';
import 'package:smart_attendance/utils/date_utils_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/ui/common/profile_screen.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

// --- IMPORT BARU & PERBAIKAN ---
import 'package:smart_attendance/models/user_profile.dart';
import 'package:smart_attendance/ui/common/scanner_screen.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/ui/common/ai_chat_widget.dart'; // IMPORT INI WAJIB ADA

class SaDashboard extends StatefulWidget {
  const SaDashboard({super.key});

  @override
  State<SaDashboard> createState() => _SaDashboardState();
}

class _SaDashboardState extends State<SaDashboard> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final AttendanceService _service = AttendanceService();
  final _orgService = ServiceLocator.instance.organizationService;
  final _exportService = ServiceLocator.instance.exportService;
  final _authService = ServiceLocator.instance.authService;

  String _userName = "Super Admin";
  UserProfile? _userProfile;
  List<Map<String, dynamic>> _recentLogs = [];
  Map<String, dynamic> _todayStats = {'total_checkins': 0, 'active_users': 0};
  bool _isLoading = true;
  String _aiSummary = "Memuat data presensi...";

  // Data untuk Quick Actions Grid
  late final List<_ActionCardData> _quickActions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Inisialisasi data di sini agar bisa akses AppLocalizations
    _quickActions = _getQuickActions(context);
  }

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // ===========================================================================
  // 1. LOGIKA DATA
  // ===========================================================================

  Future<void> _loadDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // Pengecekan sesi pengguna
      final user = _supabase.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Menjalankan semua pengambilan data secara paralel untuk efisiensi
      final results = await Future.wait([
        _service.fetchUserProfileWithHierarchy(user.id),
        _service.fetchRecentAttendanceLogs(),
        _service.fetchDailyStatsRPC(),
      ]);

      // Memproses hasil dari Future.wait
      final userData = results[0] as Map<String, dynamic>?;
      final logsData = results[1] as List<Map<String, dynamic>>;
      final statsData = results[2] as Map<String, dynamic>?;

      if (mounted) {
        setState(() {
          if (userData != null) {
            _userProfile = UserProfile.fromMap(userData);
            _userName = _userProfile?.fullName ?? "Super Admin";
          }

          _recentLogs = logsData;

          if (statsData != null) {
            _todayStats = statsData;
            _aiSummary =
                "Tercatat ${statsData['total_checkins']} presensi dari ${statsData['active_users']} staf hari ini.";
          } else {
            _aiSummary = "Gagal memuat statistik harian.";
          }
        });
      }
    } catch (e) {
      if (mounted) {
        _aiSummary = AppLocalizations.of(context)!.syncFailed;
        _showSnackBar("Gagal memuat data: $e", Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // 2. FEATURE: AI ASSISTANT (S.A.R.A) & REPORTS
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
        child: AiChatWidget(userProfile: _userProfile!.toMap()),
      ),
    );
  }

  void _showUserReportPopup() {
    showDialog(
      context: context,
      builder: (context) => _UserReportDialog(
        userProfile: _userProfile,
        orgService: _orgService,
        exportService: _exportService,
      ),
    );
  }

  // --- LOGIKA SCAN ---
  Future<void> _handleMyAttendance() async {
    if (_userProfile == null) return;
    setState(() => _isLoading = true);
    try {
      final activities = await _service.fetchActivitiesHistory(
        _userProfile!.toMap(),
      );
      if (activities.isNotEmpty) {
        if (mounted) {
          final bool? result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ScannerScreen(activity: activities.first),
            ),
          );
          if (result == true) {
            _showSnackBar(
              AppLocalizations.of(context)!.attendanceSuccess,
              Colors.green,
            );
            _loadDashboardData();
          }
        }
      } else {
        _showSnackBar(
          AppLocalizations.of(context)!.noActiveActivities,
          Colors.orange,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // 3. UI BUILDERS
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final String todayDate = DateUtilsHelper.formatFullDate(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
              ),
            )
          : Stack(
              children: [
                _buildHeaderBackground(size),
                SafeArea(
                  child: RefreshIndicator(
                    onRefresh: _loadDashboardData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCustomAppBar(),
                          const SizedBox(height: 16),
                          Text(
                            "${AppLocalizations.of(context)!.welcome},",
                            style: TextStyle(
                              color: AppColors.textSecondary.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            _userName,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            todayDate,
                            style: TextStyle(
                              color: AppColors.textSecondary.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildAiInsightCard(),
                          const SizedBox(height: 24),
                          Text(
                            AppLocalizations.of(context)!.quickAccess,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildQuickActionsGrid(),
                          const SizedBox(height: 24),
                          _buildRecentActivityList(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  List<_ActionCardData> _getQuickActions(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return [
      _ActionCardData(
        label: localizations.myAttendance,
        icon: Icons.qr_code_scanner_rounded,
        color: Colors.redAccent,
        onTap: _handleMyAttendance,
      ),
      _ActionCardData(
        label: localizations.membersData,
        icon: Icons.contact_page_rounded,
        color: Colors.indigo,
        onTap: _showUserReportPopup,
      ),
      _ActionCardData(
        label: localizations.users,
        icon: Icons.people_alt_rounded,
        color: Colors.blue,
        routeName: '/sa_users',
      ),
      _ActionCardData(
        label: localizations.tokens,
        icon: Icons.vpn_key_rounded,
        color: Colors.orange,
        routeName: '/sa_token',
      ),
      _ActionCardData(
        label: localizations.divisions,
        icon: Icons.groups_3_rounded,
        color: Colors.teal,
        routeName: '/sa_groups',
      ),
      _ActionCardData(
        label: localizations.reports,
        icon: Icons.bar_chart_rounded,
        color: Colors.blueGrey,
        routeName: '/sa_reports',
      ),
      _ActionCardData(
        label: localizations.activities,
        icon: Icons.event_available_rounded,
        color: Colors.cyan,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                ActivityManagePage(userProfile: _userProfile?.toMap() ?? {}),
          ),
        ),
      ),
      _ActionCardData(
        label: localizations.permissions,
        icon: Icons.fact_check_rounded,
        color: Colors.purple,
        routeName: '/sa_leave_approval',
      ),
    ];
  }

  Widget _buildQuickActionsGrid() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.4,
      ),
      itemCount: _quickActions.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final action = _quickActions[index];
        return _actionCard(action.label, action.icon, action.color, () {
          if (action.onTap != null) {
            action.onTap!();
          } else if (action.routeName != null) {
            Navigator.pushNamed(context, action.routeName!);
          }
        });
      },
    );
  }

  Widget _buildHeaderBackground(Size size) => Container(
    height: size.height * 0.30,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppColors.emeraldDark, AppColors.emeraldPrimary],
      ),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
  );

  Widget _buildCustomAppBar() => Row(
    children: [
      Expanded(
        child: Text(
          "Dashboard Super Admin",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      Row(
        children: [
          // TOMBOL AI YANG DIKEMBALIKAN
          _appBarIcon(Icons.smart_toy_rounded, _showAiAssistant),
          _appBarIcon(
            Icons.person_rounded,
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          _appBarIcon(
            Icons.logout_rounded,
            _handleLogout,
            color: Colors.red[200],
          ),
        ],
      ),
    ],
  );

  Widget _appBarIcon(IconData icon, VoidCallback onTap, {Color? color}) =>
      IconButton(
        icon: Icon(icon, color: color ?? Colors.white, size: 22),
        onPressed: onTap,
      );

  Widget _buildAiInsightCard() => GestureDetector(
    onTap: _showAiAssistant, // Klik card juga bisa buka S.A.R.A
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.blueAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(_aiSummary, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    ),
  );

  Widget _actionCard(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget _buildRecentActivityList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.recentActivity,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.emeraldDark,
          ),
        ),
        const SizedBox(height: 12),
        if (_recentLogs.isEmpty)
          Center(
            child: Text(
              AppLocalizations.of(context)!.noActivity,
              style: const TextStyle(fontSize: 12),
            ),
          )
        else
          ..._recentLogs.map((log) {
            final profile = log['user_profiles'] as Map<String, dynamic>?;
            final activity = log['activities'] as Map<String, dynamic>?;
            final String fullName = profile?['full_name'] ?? 'Tanpa Nama';
            final String activityTitle = activity?['title'] ?? 'Tanpa Judul';

            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(fullName.isNotEmpty ? fullName[0] : '?'),
              ),
              title: Text(
                fullName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(activityTitle),
            );
          }),
      ],
    );
  }

  Future<void> _handleLogout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  void _showSnackBar(String m, Color c) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: c,
          behavior: SnackBarBehavior.floating,
        ),
      );
}

class _ActionCardData {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final String? routeName;

  _ActionCardData({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.routeName,
  });
}

/// Dialog Widget untuk Laporan Pengguna, dipisahkan untuk kebersihan kode.
class _UserReportDialog extends StatefulWidget {
  final UserProfile? userProfile;
  final dynamic orgService;
  final dynamic exportService;

  const _UserReportDialog({
    this.userProfile,
    required this.orgService,
    required this.exportService,
  });

  @override
  State<_UserReportDialog> createState() => _UserReportDialogState();
}

class _UserReportDialogState extends State<_UserReportDialog> {
  String? fGender, fEdu, fAge;
  List<Map<String, dynamic>> currentFilteredUsers = [];

  Widget _filterChip(String l, List<String> o, String? s, Function(String?) c) {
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        AppLocalizations.of(context)!.memberDataReport,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: [
                _filterChip(
                  "Gender",
                  ["Laki-laki", "Perempuan"],
                  fGender,
                  (v) => setState(() => fGender = v),
                ),
                _filterChip(
                  "Edu",
                  ["SMA/SMK", "D3", "S1", "S2"],
                  fEdu,
                  (v) => setState(() => fEdu = v),
                ),
                _filterChip(
                  "Umur",
                  ["< 20", "20-30", "> 30"],
                  fAge,
                  (v) => setState(() => fAge = v),
                ),
              ],
            ),
            const Divider(height: 24),
            Flexible(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: widget.orgService.fetchUserProfilesByHierarchy(
                  leaderProfile: widget.userProfile?.toMap() ?? {},
                  gender: fGender,
                  education: fEdu,
                  ageRange: fAge,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      ),
                    );
                  }
                  currentFilteredUsers = snap.data ?? [];
                  if (currentFilteredUsers.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        "Data tidak ditemukan.",
                        style: TextStyle(fontSize: 12),
                      ),
                    );
                  }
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
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => widget.exportService.exportUserProfilesToExcel(
                  currentFilteredUsers,
                ),
                icon: const Icon(Icons.download, color: Colors.white, size: 18),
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
    );
  }
}
