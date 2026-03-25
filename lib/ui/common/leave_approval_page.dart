import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class LeaveApprovalPage extends StatefulWidget {
  const LeaveApprovalPage({super.key});

  @override
  State<LeaveApprovalPage> createState() => _LeaveApprovalPageState();
}

class _LeaveApprovalPageState extends State<LeaveApprovalPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;

  // Info Hierarki User yang Login
  String _userRole = '';
  String? _myGroupId, _myTeamId, _mySubTeamId;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _loadUserAndFetch();
  }

  Future<void> _loadUserAndFetch() async {
    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        // 1. Ambil Profil Lengkap Pengakses
        final profile = await _supabase
            .from('user_profiles')
            .select('role, group_id, team_id, sub_team_id')
            .eq('id', user.id)
            .single();

        _userRole = profile['role'] ?? 'employee';
        _myGroupId = profile['group_id']?.toString();
        _myTeamId = profile['team_id']?.toString();
        _mySubTeamId = profile['sub_team_id']?.toString();

        await _fetchRequests();
      }
    } catch (e) {
      debugPrint("Error loading user hierarchy: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchRequests() async {
    try {
      // Fetch data dengan Join ke Activities & User Profiles
      final response = await _supabase
          .from('leave_requests')
          .select('''
            *,
            activities(title, group_id, team_id, sub_team_id),
            user_profiles(full_name)
          ''')
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> allData =
          List<Map<String, dynamic>>.from(response);

      // 2. LOGIKA SCOPING HIERARKI (Local Filtering)
      List<Map<String, dynamic>> filteredData = allData.where((item) {
        final act = item['activities'];
        if (act == null) return false;

        if (_userRole == 'super_admin') {
          return act['group_id'] == null; // Super admin kelola izin Global
        } else if (_userRole == 'group_head') {
          return act['group_id']?.toString() == _myGroupId;
        } else if (_userRole == 'team_head') {
          return act['team_id']?.toString() == _myTeamId;
        } else if (_userRole == 'sub_team_head') {
          return act['sub_team_id']?.toString() == _mySubTeamId;
        }
        return false;
      }).toList();

      if (mounted) {
        setState(() {
          _requests = filteredData;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetch requests: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    // Tampilkan Loading Overlay
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await _supabase
          .from('leave_requests')
          .update({'status': newStatus})
          .eq('id', id);

      if (mounted) Navigator.pop(context); // Tutup loading

      await _fetchRequests(); // Refresh data

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Permohonan izin telah ${newStatus == 'approved' ? 'disetujui' : 'ditolak'}",
            ),
            backgroundColor: newStatus == 'approved'
                ? Colors.green
                : Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint("Error update status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      appBar: AppBar(
        title: const Text(
          "Persetujuan Izin",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadUserAndFetch,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : _requests.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: _requests.length,
              itemBuilder: (context, index) =>
                  _buildRequestCard(_requests[index]),
            ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> req) {
    final status = req['status'] ?? 'pending';
    final activityName = req['activities']?['title'] ?? 'Kegiatan';
    final userName = req['user_profiles']?['full_name'] ?? 'Karyawan';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              activityName,
              style: TextStyle(
                color: _emeraldPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const Divider(height: 24),

            _infoItem(Icons.category_outlined, "Tipe: ${req['type']}"),
            const SizedBox(height: 8),
            _infoItem(Icons.notes_rounded, "Alasan: ${req['reason']}"),

            if (req['attachment_url'] != null) ...[
              const SizedBox(height: 16),
              _buildAttachmentButton(req['attachment_url']),
            ],

            if (status == 'pending') ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateStatus(req['id'], 'rejected'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text("Tolak"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateStatus(req['id'], 'approved'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _emeraldPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Setujui",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.grey[700], fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentButton(String url) {
    return InkWell(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue.withOpacity(0.2)),
        ),
        child: const Row(
          children: [
            Icon(Icons.image_search_rounded, size: 18, color: Colors.blue),
            SizedBox(width: 10),
            Text(
              "Buka Lampiran Bukti",
              style: TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = status == 'approved'
        ? Colors.green
        : (status == 'rejected' ? Colors.red : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fact_check_outlined, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "Tidak ada permohonan izin",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
