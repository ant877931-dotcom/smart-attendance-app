import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/user_service.dart';

class SaUsersPage extends StatefulWidget {
  const SaUsersPage({super.key});

  @override
  State<SaUsersPage> createState() => _SaUsersPageState();
}

class _SaUsersPageState extends State<SaUsersPage> {
  final UserService _userService = UserService();
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await _userService.fetchAllUsers();
    if (mounted)
      setState(() {
        _users = data;
        _isLoading = false;
      });
  }

  void _showEditDialog(Map<String, dynamic> user) async {
    String selectedRole = user['role'] ?? 'employee';
    String? sDiv = user['group_id']?.toString();
    String? sTeam = user['team_id']?.toString();
    String? sSub = user['sub_team_id']?.toString();
    String? sParent = user['parent_id']?.toString();

    List<Map<String, dynamic>> divs = await _userService.fetchDivisions();
    List<Map<String, dynamic>> teams = sDiv != null
        ? await _userService.fetchTeams(sDiv)
        : [];
    List<Map<String, dynamic>> subs = sTeam != null
        ? await _userService.fetchSubTeams(sTeam)
        : [];
    List<Map<String, dynamic>> superiors = await _userService
        .fetchPotentialSuperiors();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          title: Text("Edit Hierarki ${user['full_name']}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDrop<String>("Role", selectedRole, [
                  'super_admin',
                  'division_head',
                  'group_head',
                  'team_lead',
                  'sub_team_lead',
                  'employee',
                ], (v) => setSt(() => selectedRole = v!)),
                const SizedBox(height: 10),
                _buildManualDrop("Divisi", sDiv, divs, 'group_name', (v) async {
                  setSt(() {
                    sDiv = v;
                    sTeam = null;
                    sSub = null;
                    teams = [];
                    subs = [];
                  });
                  if (v != null) {
                    var t = await _userService.fetchTeams(v);
                    setSt(() => teams = t);
                  }
                }),
                const SizedBox(height: 10),
                _buildManualDrop("Tim", sTeam, teams, 'team_name', (v) async {
                  setSt(() {
                    sTeam = v;
                    sSub = null;
                    subs = [];
                  });
                  if (v != null) {
                    var sb = await _userService.fetchSubTeams(v);
                    setSt(() => subs = sb);
                  }
                }),
                const SizedBox(height: 10),
                _buildManualDrop(
                  "Sub-Tim",
                  sSub,
                  subs,
                  'sub_team_name',
                  (v) => setSt(() => sSub = v),
                ),
                const SizedBox(height: 10),
                _buildManualDrop(
                  "Atasan Langsung",
                  sParent,
                  superiors,
                  'full_name',
                  (v) => setSt(() => sParent = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: () async {
                await _userService.updateUserRole(
                  userId: user['id'],
                  newRole: selectedRole,
                  groupId: sDiv,
                  teamId: sTeam,
                  subTeamId: sSub,
                  parentId: sParent,
                );
                Navigator.pop(context);
                _loadData();
              },
              child: const Text("Simpan"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualDrop(
    String label,
    String? value,
    List<Map<String, dynamic>> items,
    String displayKey,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text("Pilih $label"),
          items: items
              .map(
                (e) => DropdownMenuItem(
                  value: e['id'].toString(),
                  child: Text(e[displayKey]),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDrop<T>(
    String label,
    T value,
    List<T> items,
    Function(T?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e.toString())))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manajemen User"), centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _users.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, i) {
                final u = _users[i];
                return Card(
                  child: ListTile(
                    title: Text(
                      u['full_name'] ?? 'No Name',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Role: ${u['role']}"),
                        Text(
                          "Unit: ${u['groups']?['group_name'] ?? '-'} > ${u['teams']?['team_name'] ?? '-'}",
                        ),
                        if (u['superior'] != null)
                          Text(
                            "Atasan: ${u['superior']['full_name']}",
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit, color: Colors.orange),
                      onPressed: () => _showEditDialog(u),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
