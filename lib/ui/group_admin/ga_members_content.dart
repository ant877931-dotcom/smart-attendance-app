import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

class GaMembersContent extends StatefulWidget {
  final String groupId;
  const GaMembersContent({super.key, required this.groupId});

  @override
  State<GaMembersContent> createState() => _GaMembersContentState();
}

class _GaMembersContentState extends State<GaMembersContent> {
  final _orgService = ServiceLocator.instance.organizationService;

  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    // Mengambil data anggota berdasarkan ID unit (Group/Team/Sub-Team)
    final data = await _orgService.fetchGroupMembers(widget.groupId);
    if (mounted) {
      setState(() {
        _members = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.memberList,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.emeraldPrimary,
        elevation: 0,
        centerTitle: true,
        // Garis pembatas halus
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1.0),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppColors.emeraldPrimary),
            )
          : _members.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadMembers,
              color: AppColors.emeraldPrimary,
              child: ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: _members.length,
                itemBuilder: (context, index) {
                  final m = _members[index];
                  return _buildMemberCard(m);
                },
              ),
            ),
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> member) {
    final String fullName = member['full_name'] ?? "Tanpa Nama";
    final String role = member['role'] ?? "employee";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.emeraldPrimary.withOpacity(0.1),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            backgroundColor: AppColors.emeraldPrimary.withOpacity(0.1),
            child: Text(
              fullName.isNotEmpty ? fullName[0].toUpperCase() : "?",
              style: TextStyle(
                color: AppColors.emeraldPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        title: Text(
          fullName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: _buildRoleBadge(role),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: Colors.grey[300]),
        onTap: () {
          // Navigasi ke detail performa anggota jika diperlukan
        },
      ),
    );
  }

  Widget _buildRoleBadge(String role) {
    Color color;
    String label;

    switch (role) {
      case 'group_head':
        color = AppColors.emeraldPrimary;
        label = AppLocalizations.of(context)!.headOfDivision;
        break;
      case 'team_head':
        color = Colors.blue;
        label = AppLocalizations.of(context)!.headOfTeam;
        break;
      case 'sub_team_head':
        color = Colors.orange;
        label = AppLocalizations.of(context)!.headOfSubTeam;
        break;
      default:
        color = Colors.grey[600]!;
        label = AppLocalizations.of(context)!.staff;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.noMembers,
            style: TextStyle(
              color: Colors.grey[400],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
