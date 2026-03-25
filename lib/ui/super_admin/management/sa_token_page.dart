import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SaTokenPage extends StatefulWidget {
  const SaTokenPage({super.key});

  @override
  State<SaTokenPage> createState() => _SaTokenPageState();
}

class _SaTokenPageState extends State<SaTokenPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  // --- TEMA WARNA EMERALD ---
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  List<Map<String, dynamic>> _tokens = [];
  List<Map<String, dynamic>> _groups = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final tokenRes = await _supabase
          .from('registration_tokens')
          .select('*, groups(group_name)')
          .order('is_used', ascending: true)
          .order('created_at', ascending: false);

      final groupRes = await _supabase
          .from('groups')
          .select('id, group_name')
          .order('group_name');

      setState(() {
        _tokens = List<Map<String, dynamic>>.from(tokenRes);
        _groups = List<Map<String, dynamic>>.from(groupRes);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) _showSnackBar('Gagal memuat data: $e', Colors.redAccent);
      setState(() => _isLoading = false);
    }
  }

  String _generateRandomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return String.fromCharCodes(
      Iterable.generate(
        6,
        (_) => chars.codeUnitAt(Random().nextInt(chars.length)),
      ),
    );
  }

  // ===========================================================================
  // UI COMPONENTS
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      appBar: AppBar(
        title: const Text(
          'Token Registrasi',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateTokenDialog,
        backgroundColor: _emeraldPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.vpn_key_rounded, color: Colors.white),
        label: const Text(
          "Buat Token",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: _emeraldPrimary,
              child: _tokens.isEmpty ? _buildEmptyState() : _buildTokenList(),
            ),
    );
  }

  Widget _buildTokenList() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _tokens.length,
      itemBuilder: (context, index) => _buildTokenCard(_tokens[index]),
    );
  }

  Widget _buildTokenCard(Map<String, dynamic> tokenData) {
    final bool isUsed = tokenData['is_used'] == true;

    // ✅ PERBAIKAN: Gunakan ['token'] sesuai nama kolom di database
    // ✅ Tambahkan ?? '' sebagai pengaman agar tidak Null
    final String code = (tokenData['token'] ?? '').toString();

    final String group = (tokenData['groups']?['group_name'] ?? 'Pusat')
        .toString();

    // Memperjelas tampilan Role
    String roleLabel = 'Karyawan';
    if (tokenData['role'] == 'group_head' ||
        tokenData['role'] == 'division_head') {
      roleLabel = 'Kepala Divisi';
    } else if (tokenData['role'] == 'team_lead') {
      roleLabel = 'Kepala Tim';
    } else if (tokenData['role'] == 'sub_team_lead') {
      roleLabel = 'Kepala Sub-Tim';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isUsed ? Colors.grey[50] : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isUsed
              ? Colors.grey.withOpacity(0.1)
              : _emeraldPrimary.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isUsed ? Colors.grey[200] : _emeraldPrimary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isUsed ? Icons.check_rounded : Icons.lock_open_rounded,
            color: isUsed ? Colors.grey : _emeraldPrimary,
            size: 20,
          ),
        ),
        title: Text(
          code, // Menampilkan kode token (misal: 1A7HBR)
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 2,
            color: isUsed ? Colors.grey : Colors.black87,
            decoration: isUsed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            children: [
              _badge(group, Colors.blue),
              _badge(roleLabel, isUsed ? Colors.grey : Colors.orange),
            ],
          ),
        ),
        trailing: isUsed
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _iconAction(Icons.copy_rounded, Colors.grey, () {
                    Clipboard.setData(ClipboardData(text: code));
                    _showSnackBar('Token disalin!', _emeraldPrimary);
                  }),
                  const SizedBox(width: 8),
                  _iconAction(
                    Icons.delete_outline_rounded,
                    Colors.redAccent,
                    () => _deleteToken(tokenData['id']),
                  ),
                ],
              ),
      ),
    );
  }

  // ===========================================================================
  // LOGIKA DIALOG & ACTIONS
  // ===========================================================================

  void _showCreateTokenDialog() {
    String? selGroup;
    String selRole = 'user';
    String code = _generateRandomCode();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          title: const Text(
            "Buat Token Akses",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: _emeraldPrimary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    code,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                      color: _emeraldPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _dropdown(
                'Pilih Divisi',
                _groups.map((g) => g['group_name'].toString()).toList(),
                (v) {
                  final found = _groups.firstWhere(
                    (element) => element['group_name'] == v,
                  );
                  setSt(() => selGroup = found['id'].toString());
                },
              ),
              const SizedBox(height: 12),
              _dropdown(
                'Role',
                ['Karyawan', 'Kepala Divisi'],
                (v) => setSt(
                  () => selRole = v == 'Karyawan' ? 'user' : 'group_head',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: selGroup == null
                  ? null
                  : () {
                      _createToken(code, selRole, selGroup!);
                      Navigator.pop(context);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "Simpan Token",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _dropdown(
    String hint,
    List<String> items,
    Function(String?) onChange,
  ) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: hint,
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChange,
    );
  }

  // --- SUPABASE LOGICS ---

  Future<void> _createToken(String code, String role, String gid) async {
    try {
      await _supabase.from('registration_tokens').insert({
        'token_code': code,
        'role': role,
        'group_id': gid,
        'created_by': _supabase.auth.currentUser!.id,
      });
      _loadData();
      _showSnackBar('Token berhasil dibuat!', _emeraldPrimary);
    } catch (e) {
      _showSnackBar('Gagal: $e', Colors.redAccent);
    }
  }

  Future<void> _deleteToken(int id) async {
    try {
      await _supabase.from('registration_tokens').delete().eq('id', id);
      _loadData();
    } catch (e) {
      _showSnackBar('Gagal hapus', Colors.redAccent);
    }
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
          Icon(Icons.vpn_key_off_outlined, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "Belum ada token aktif",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
