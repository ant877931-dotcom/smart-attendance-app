import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

class SaGroupsPage extends StatefulWidget {
  const SaGroupsPage({super.key});

  @override
  State<SaGroupsPage> createState() => _SaGroupsPageState();
}

class _SaGroupsPageState extends State<SaGroupsPage> {
  final _orgService = ServiceLocator.instance.organizationService;
  final _groupNameController = TextEditingController();

  List<Map<String, dynamic>> _groups = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchGroups();
  }

  Future<void> _fetchGroups() async {
    setState(() => _isLoading = true);
    try {
      final groups = await _orgService.fetchGroups();
      if (mounted) {
        setState(() {
          _groups = groups;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar(
          'Gagal memuat data grup: ${e.toString()}',
          Colors.redAccent,
        );
      }
    }
  }

  // ===========================================================================
  // LOGIKA CRUD
  // ===========================================================================

  Future<void> _createGroup() async {
    final groupName = _groupNameController.text.trim();
    if (groupName.isEmpty) return;
    try {
      await _orgService.createGroup(groupName);
      if (mounted) {
        Navigator.pop(context);
        _fetchGroups();
        _showSnackBar(
          AppLocalizations.of(context)!.divisionAdded,
          AppColors.emeraldPrimary,
        );
      }
    } catch (e) {
      _showSnackBar(
        AppLocalizations.of(context)!.failedToAddDivision,
        Colors.redAccent,
      );
    }
  }

  Future<void> _updateGroup(String groupId, String newName) async {
    if (newName.isEmpty) return;
    try {
      await _orgService.updateGroup(groupId, newName);
      if (mounted) {
        Navigator.pop(context);
        _fetchGroups();
        _showSnackBar(
          AppLocalizations.of(context)!.divisionUpdated,
          Colors.orange,
        );
      }
    } catch (e) {
      _showSnackBar(
        AppLocalizations.of(context)!.failedToUpdateDivision,
        Colors.redAccent,
      );
    }
  }

  Future<void> _deleteGroup(String groupId, String groupName) async {
    final bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            title: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 48,
            ),
            content: Text(
              AppLocalizations.of(context)!.deleteConfirmation(groupName),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppLocalizations.of(context)!.delete,
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        await _orgService.deleteGroup(groupId);
        _fetchGroups();
      } catch (e) {
        _showSnackBar(
          AppLocalizations.of(context)!.failedToDeleteDivision,
          Colors.redAccent,
        );
      }
    }
  }

  // ===========================================================================
  // UI COMPONENTS
  // ===========================================================================

  void _showGroupDialog({Map<String, dynamic>? group}) {
    final isEditing = group != null;
    _groupNameController.text = isEditing ? (group['group_name'] ?? '') : '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: Text(
          isEditing
              ? AppLocalizations.of(context)!.editDivision
              : AppLocalizations.of(context)!.newDivision,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: _groupNameController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: AppLocalizations.of(context)!.divisionNameHint,
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            onPressed: () => isEditing
                ? _updateGroup(
                    group['id'].toString(),
                    _groupNameController.text.trim(),
                  )
                : _createGroup(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emeraldPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isEditing
                  ? AppLocalizations.of(context)!.save
                  : AppLocalizations.of(context)!.add,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.manageDivisions,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.emeraldPrimary,
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGroupDialog(),
        label: Text(
          AppLocalizations.of(context)!.addDivision,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        backgroundColor: AppColors.emeraldPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppColors.emeraldPrimary),
            )
          : RefreshIndicator(
              onRefresh: _fetchGroups,
              color: AppColors.emeraldPrimary,
              child: _groups.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: _groups.length,
                      itemBuilder: (context, index) =>
                          _buildGroupCard(_groups[index]),
                    ),
            ),
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> group) {
    // 1. Nama Divisi
    final String groupName = (group['group_name'] ?? 'Tanpa Nama').toString();

    // 2. Ambil list user dari hasil join (Pastikan query di Service sudah benar)
    final List usersInGroup = group['user_profiles'] ?? [];

    // 3. CARI ROLE 'group_head' (Sesuai dengan gambar database Anda)
    final headData = usersInGroup.firstWhere(
      (u) =>
          u['role'] ==
          'group_head', // 👈 Diubah dari division_head ke group_head
      orElse: () => null,
    );

    final bool hasHead = headData != null;
    final String headName = hasHead
        ? (headData['full_name'] ?? 'Tanpa Nama').toString()
        : "Belum ada Kepala";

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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar Divisi
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                color: AppColors.emeraldPrimary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  groupName.isNotEmpty ? groupName[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.emeraldPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Info Divisi
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    groupName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        hasHead
                            ? Icons.verified_user_rounded
                            : Icons.stars_rounded,
                        size: 14,
                        color: hasHead ? AppColors.emeraldPrimary : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hasHead ? "Kepala: $headName" : headName,
                          style: TextStyle(
                            fontSize: 11,
                            color: hasHead
                                ? AppColors.emeraldPrimary
                                : Colors.grey[600],
                            fontWeight: hasHead
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Tombol Edit/Hapus
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionIconButton(
                  Icons.edit_outlined,
                  Colors.orange,
                  () => _showGroupDialog(group: group),
                ),
                const SizedBox(width: 8),
                _actionIconButton(
                  Icons.delete_outline_rounded,
                  Colors.redAccent,
                  () => _deleteGroup(group['id'].toString(), groupName),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionIconButton(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.corporate_fare_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.noDivisions,
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
