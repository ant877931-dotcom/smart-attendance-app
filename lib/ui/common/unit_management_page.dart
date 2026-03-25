import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UnitManagementPage extends StatefulWidget {
  final Map<String, dynamic> userProfile;

  const UnitManagementPage({super.key, required this.userProfile});

  @override
  State<UnitManagementPage> createState() => _UnitManagementPageState();
}

class _UnitManagementPageState extends State<UnitManagementPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _units = [];
  bool _isLoading = true;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _emeraldDark = const Color(0xFF1B4332);

  @override
  void initState() {
    super.initState();
    _fetchUnits();
  }

  // --- 1. LOGIKA MENGAMBIL DATA ---
  Future<void> _fetchUnits() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final rawRole = widget.userProfile['role']
          ?.toString()
          .toLowerCase()
          .trim();
      final groupId = widget.userProfile['group_id'];
      final teamId = widget.userProfile['team_id'];
      final subTeamId = widget.userProfile['sub_team_id'];

      dynamic response;

      if (rawRole == 'division_head' || rawRole == 'group_head') {
        // MAUDY: Melihat daftar Tim
        response = await _supabase
            .from('teams')
            .select()
            .eq('division_id', groupId)
            .order('team_name');
      } else if (rawRole == 'team_lead') {
        // TEAM LEAD: Melihat daftar Sub-Tim
        response = await _supabase
            .from('sub_teams')
            .select()
            .eq('team_id', teamId)
            .order('sub_team_name');
      } else if (rawRole == 'sub_team_lead') {
        // SUB TEAM LEAD: Hanya melihat Sub-Tim miliknya sendiri (Read Only)
        response = await _supabase
            .from('sub_teams')
            .select()
            .eq('id', subTeamId);
      }

      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(response ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      _showSnackBar("Gagal memuat data: $e", Colors.redAccent);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. LOGIKA CREATE (Proteksi Role) ---
  Future<void> _createNewUnit(String name) async {
    final rawRole = widget.userProfile['role']?.toString().toLowerCase().trim();

    try {
      if (rawRole == 'division_head' || rawRole == 'group_head') {
        await _supabase.from('teams').insert({
          'team_name': name,
          'division_id': widget.userProfile['group_id'],
        });
      } else if (rawRole == 'team_lead') {
        await _supabase.from('sub_teams').insert({
          'sub_team_name': name,
          'team_id': widget.userProfile['team_id'],
        });
      } else {
        // Proteksi Tambahan: Sub Team Lead tidak boleh sampai sini
        throw "Anda tidak memiliki akses membuat unit baru.";
      }

      if (mounted) {
        Navigator.pop(context);
        _showSnackBar("✅ Berhasil disimpan", _emeraldPrimary);
        _fetchUnits();
      }
    } catch (e) {
      _showSnackBar("Gagal: $e", Colors.redAccent);
    }
  }

  // --- 3. UI BUILDER ---
  @override
  Widget build(BuildContext context) {
    final rawRole = widget.userProfile['role']?.toString().toLowerCase().trim();

    // --- LOGIKA MENENTUKAN TAMPILAN ---
    String labelBesar = "Unit";
    bool canAdd = true; // Default bisa nambah

    if (rawRole == 'division_head' || rawRole == 'group_head') {
      labelBesar = "Tim";
    } else if (rawRole == 'team_lead') {
      labelBesar = "Sub-Tim";
    } else if (rawRole == 'sub_team_lead') {
      labelBesar = "Info Unit"; // Label berubah jadi Info
      canAdd = false; // ⛔ MATIKAN AKSES TAMBAH
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: Text(canAdd ? "Kelola $labelBesar" : labelBesar),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_emeraldDark, _emeraldPrimary]),
          ),
        ),
        foregroundColor: Colors.white,
      ),

      // 🛡️ TOMBOL TAMBAH HANYA MUNCUL JIKA canAdd == TRUE
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => _showAddDialog(labelBesar),
              backgroundColor: _emeraldPrimary,
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(
                "Tambah $labelBesar",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null, // Jika sub_team_lead, tombol hilang (null)

      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : _units.isEmpty
          ? _buildEmptyState(labelBesar)
          : _buildUnitList(),
    );
  }

  Widget _buildUnitList() {
    final rawRole = widget.userProfile['role']?.toString().toLowerCase().trim();
    final bool isReadOnly = rawRole == 'sub_team_lead';

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _units.length,
      itemBuilder: (context, index) {
        final item = _units[index];
        final name = item['team_name'] ?? item['sub_team_name'] ?? "Unit";

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.withOpacity(0.1)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: _emeraldPrimary.withOpacity(0.1),
              child: Icon(
                isReadOnly ? Icons.info_outline : Icons.hub_rounded,
                color: _emeraldPrimary,
                size: 20,
              ),
            ),
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              isReadOnly
                  ? "Unit Anda (Tidak bisa tambah sub-tim)"
                  : "ID: ${item['id'].toString().substring(0, 8)}",
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            // Jika read-only, tidak perlu icon panah chevron
            trailing: isReadOnly
                ? null
                : const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String label) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.layers_clear_outlined, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "Belum ada data $label.",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  void _showAddDialog(String label) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text("Tambah $label Baru"),
        content: TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: "Contoh: Nama $label"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () => _createNewUnit(nameCtrl.text),
            style: ElevatedButton.styleFrom(backgroundColor: _emeraldPrimary),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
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
