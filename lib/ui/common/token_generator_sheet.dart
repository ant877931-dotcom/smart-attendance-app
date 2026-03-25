import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

class TokenGeneratorSheet extends StatefulWidget {
  final Map<String, dynamic> userProfile;

  const TokenGeneratorSheet({super.key, required this.userProfile});

  @override
  State<TokenGeneratorSheet> createState() => _TokenGeneratorSheetState();
}

class _TokenGeneratorSheetState extends State<TokenGeneratorSheet> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _selectedRole;
  String? _selectedTargetId;
  bool _isGenerating = false;
  String _generatedToken = "";

  String _userRole = "";
  List<Map<String, dynamic>> _targetUnits = [];

  @override
  void initState() {
    super.initState();
    _userRole = (widget.userProfile['role'] ?? '').toString().toLowerCase();
    _loadAvailableUnits();
  }

  // --- 🛡️ FIX 1: LOGIKA SCOPING UNIT (Menambahkan Super Admin) ---
  Future<void> _loadAvailableUnits() async {
    try {
      if (_userRole == 'super_admin') {
        // Super Admin bisa melihat semua Group (Divisi)
        final data = await _supabase
            .from('groups')
            .select()
            .order('group_name');
        setState(() => _targetUnits = List<Map<String, dynamic>>.from(data));
      } else if (_userRole == 'division_head' || _userRole == 'group_head') {
        final data = await _supabase
            .from('teams')
            .select()
            .eq('division_id', widget.userProfile['group_id'] ?? '')
            .order('team_name');
        setState(() => _targetUnits = List<Map<String, dynamic>>.from(data));
      } else if (_userRole == 'team_lead') {
        final data = await _supabase
            .from('sub_teams')
            .select()
            .eq('team_id', widget.userProfile['team_id'] ?? '')
            .order('sub_team_name');
        setState(() => _targetUnits = List<Map<String, dynamic>>.from(data));
      } else if (_userRole == 'sub_team_lead') {
        final data = await _supabase
            .from('sub_teams')
            .select()
            .eq('id', widget.userProfile['sub_team_id'] ?? '');
        setState(() {
          _targetUnits = List<Map<String, dynamic>>.from(data);
          if (_targetUnits.isNotEmpty) {
            _selectedTargetId = _targetUnits.first['id'].toString();
          }
          _selectedRole = 'employee';
        });
      }
    } catch (e) {
      debugPrint("Error Load Units: $e");
    }
  }

  // --- 🛡️ FIX 2: LOGIKA DROPDOWN ROLE (Menambahkan Super Admin) ---
  List<Map<String, String>> _getAvailableRoles() {
    if (_userRole == 'super_admin') {
      return [
        {'value': 'group_head', 'label': 'Kepala Divisi'},
        {'value': 'team_lead', 'label': 'Kepala Tim'},
        {'value': 'employee', 'label': 'Karyawan'},
      ];
    } else if (_userRole == 'division_head' || _userRole == 'group_head') {
      return [
        {'value': 'team_lead', 'label': 'Kepala Tim'},
        {'value': 'employee', 'label': 'Karyawan'},
      ];
    } else if (_userRole == 'team_lead') {
      return [
        {'value': 'sub_team_lead', 'label': 'Kepala Sub-Tim'},
        {'value': 'employee', 'label': 'Karyawan'},
      ];
    } else {
      return [
        {'value': 'employee', 'label': 'Karyawan'},
      ];
    }
  }

  Future<void> _createToken() async {
    if (_selectedRole == null || _selectedTargetId == null) {
      _showSnackBar("Mohon lengkapi pilihan!", Colors.orange);
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final newToken = _generateRandomToken();
      final Map<String, dynamic> insertData = {
        'token': newToken,
        'role': _selectedRole,
        'created_by': _supabase.auth.currentUser?.id,
        'is_active': true,
      };

      // 🛡️ FIX 3: LOGIKA MAPPING ID (Menyesuaikan Hierarki)
      if (_userRole == 'super_admin') {
        insertData['group_id'] = _selectedTargetId;
      } else if (_userRole == 'team_lead') {
        insertData['group_id'] = widget.userProfile['group_id'];
        insertData['team_id'] = widget.userProfile['team_id'];
        insertData['sub_team_id'] = _selectedTargetId;
      } else if (_userRole == 'sub_team_lead') {
        insertData['group_id'] = widget.userProfile['group_id'];
        insertData['team_id'] = widget.userProfile['team_id'];
        insertData['sub_team_id'] = widget.userProfile['sub_team_id'];
      } else {
        // division_head / group_head
        insertData['group_id'] = widget.userProfile['group_id'];
        insertData['team_id'] = _selectedTargetId;
      }

      await _supabase.from('registration_tokens').insert(insertData);
      setState(() {
        _generatedToken = newToken;
        _isGenerating = false;
      });
    } catch (e) {
      _showSnackBar("Gagal: $e", Colors.redAccent);
      setState(() => _isGenerating = false);
    }
  }

  String _generateRandomToken() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(
      6,
      (i) => chars[Random().nextInt(chars.length)],
    ).join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(),
          const SizedBox(height: 24),
          const Text(
            "Generate Token Baru",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          _buildDropdown(
            "Role Anggota",
            _selectedRole,
            _getAvailableRoles()
                .map(
                  (e) => DropdownMenuItem(
                    value: e['value'],
                    child: Text(e['label'] ?? 'Unknown'),
                  ),
                )
                .toList(),
            _userRole == 'sub_team_lead'
                ? null
                : (v) => setState(() => _selectedRole = v),
          ),

          const SizedBox(height: 16),

          // --- 🛡️ FIX 4: PENANGGANAN NULL PADA LIST MAPPING ---
          _buildDropdown(
            _userRole == 'super_admin'
                ? "Divisi Tujuan"
                : (_userRole == 'division_head' || _userRole == 'group_head'
                      ? "Tim Tujuan"
                      : "Sub-Tim Tujuan"),
            _selectedTargetId,
            _targetUnits.map((e) {
              // Mencari nama field secara dinamis agar tidak Null
              String displayName = "Pusat";
              if (_userRole == 'super_admin')
                displayName = e['group_name']?.toString() ?? 'Divisi';
              else if (_userRole == 'division_head' ||
                  _userRole == 'group_head')
                displayName = e['team_name']?.toString() ?? 'Tim';
              else
                displayName = e['sub_team_name']?.toString() ?? 'Sub-Tim';

              return DropdownMenuItem<String>(
                value: e['id']?.toString() ?? '',
                child: Text(displayName),
              );
            }).toList(),
            (v) => setState(() => _selectedTargetId = v),
          ),

          const SizedBox(height: 32),
          _generatedToken.isEmpty ? _buildSubmitButton() : _buildTokenResult(),
        ],
      ),
    );
  }

  // --- Widgets Tetap Sama dengan Penambahan Casting ---
  Widget _buildHandle() => Container(
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: Colors.grey[300],
      borderRadius: BorderRadius.circular(10),
    ),
  );

  Widget _buildDropdown(
    String l,
    String? v,
    List<DropdownMenuItem<String>> i,
    Function(String?)? c,
  ) {
    return DropdownButtonFormField<String>(
      value: v,
      items: i,
      onChanged: c,
      decoration: InputDecoration(
        labelText: l,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        filled: c == null,
        fillColor: c == null ? Colors.grey[100] : null,
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _isGenerating ? null : _createToken,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2D5A27),
        minimumSize: const Size(double.infinity, 55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: _isGenerating
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
              "BUAT KODE AKSES",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }

  Widget _buildTokenResult() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _generatedToken,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: Color(0xFF2D5A27),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _generatedToken));
                  _showSnackBar("📋 Kode disalin!", const Color(0xFF2D5A27));
                },
                icon: const Icon(Icons.copy_rounded, color: Color(0xFF2D5A27)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          "✅ Kode akses berhasil dibuat.",
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ],
    );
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
