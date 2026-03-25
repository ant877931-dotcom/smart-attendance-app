import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/core/services/profile_service.dart';
import 'package:smart_attendance/core/services/face_recognition_service.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final FaceRecognitionService _faceService = FaceRecognitionService();
  final BiometricService _bioService = BiometricService();
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;
  bool _isEditing = false;
  bool _hasFaceRegistered = false;
  bool _isRegisteringFace = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _umurController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _selectedJK;
  String? _selectedPendidikan;
  String? _selectedStatus;
  String _email = "";
  String _role = "";
  String _groupName = "-";

  final List<String> _listJK = ["Laki-laki", "Perempuan"];
  final List<String> _listPendidikan = [
    "SD",
    "SMP",
    "SMA/SMK",
    "D3",
    "S1",
    "S2",
    "S3",
  ];
  final List<String> _listStatus = ["Belum Menikah", "Menikah", "Cerai"];

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final data = await _profileService.fetchUserProfile();

    // Check if user has face template registered
    final userId = _supabase.auth.currentUser?.id;
    if (userId != null) {
      final hasFace = await _faceService.hasFaceTemplate(userId);
      if (mounted) {
        setState(() => _hasFaceRegistered = hasFace);
      }
    }

    if (data != null && mounted) {
      setState(() {
        _nameController.text = data['full_name'] ?? "";
        _umurController.text = data['umur']?.toString() ?? "";
        _selectedJK = data['jenis_kelamin'];
        _selectedPendidikan = data['pendidikan'];
        _selectedStatus = data['status_pernikahan'];
        _email = _supabase.auth.currentUser?.email ?? "-";
        _role = data['role'] ?? "employee";
        _groupName = data['groups']?['group_name'] ?? "-";
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    final error = await _profileService.updateUserProfile(
      fullName: _nameController.text.trim(),
      umur: int.tryParse(_umurController.text) ?? 0,
      jenisKelamin: _selectedJK ?? "",
      pendidikan: _selectedPendidikan ?? "",
      statusPernikahan: _selectedStatus ?? "",
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        setState(() => _isEditing = false);
        _showSnackBar("Profil berhasil diperbarui!", Colors.green);
        _loadProfile();
      } else {
        _showSnackBar(error, Colors.redAccent);
      }
    }
  }

  // ===========================================================================
  // UI COMPONENTS (MODERN SOFT DESIGN)
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: const Text(
          "Profil Saya",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit_note_rounded),
            onPressed: () => setState(() => _isEditing = !_isEditing),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  _buildAvatarSection(),
                  const SizedBox(height: 40),

                  _buildSectionTitle("INFORMASI PEKERJAAN"),
                  _buildInfoCard(
                    Icons.badge_rounded,
                    "Jabatan",
                    _translateRole(_role),
                  ),
                  _buildInfoCard(
                    Icons.business_rounded,
                    "Unit Kerja",
                    _groupName,
                  ),

                  const SizedBox(height: 30),
                  _buildSectionTitle("DATA PRIBADI"),

                  if (!_isEditing) ...[
                    _buildInfoCard(
                      Icons.person_outline,
                      "Nama Lengkap",
                      _nameController.text,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInfoCard(
                            Icons.cake_outlined,
                            "Umur",
                            "${_umurController.text} Tahun",
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoCard(
                            Icons.wc_rounded,
                            "Gender",
                            _selectedJK ?? "-",
                          ),
                        ),
                      ],
                    ),
                    _buildInfoCard(
                      Icons.school_outlined,
                      "Pendidikan",
                      _selectedPendidikan ?? "-",
                    ),
                    _buildInfoCard(
                      Icons.favorite_outline,
                      "Status",
                      _selectedStatus ?? "-",
                    ),
                  ] else ...[
                    _buildEditInput(
                      _nameController,
                      "Nama Lengkap",
                      Icons.person_outline,
                    ),
                    _buildEditInput(
                      _umurController,
                      "Umur",
                      Icons.calendar_today,
                      isNumber: true,
                    ),
                    _buildEditDropdown(
                      "Jenis Kelamin",
                      Icons.wc,
                      _selectedJK,
                      _listJK,
                      (v) => setState(() => _selectedJK = v),
                    ),
                    _buildEditDropdown(
                      "Pendidikan",
                      Icons.school_outlined,
                      _selectedPendidikan,
                      _listPendidikan,
                      (v) => setState(() => _selectedPendidikan = v),
                    ),
                    _buildEditDropdown(
                      "Status",
                      Icons.favorite_border,
                      _selectedStatus,
                      _listStatus,
                      (v) => setState(() => _selectedStatus = v),
                    ),
                    const SizedBox(height: 20),
                    _buildPrimaryButton(
                      "SIMPAN PERUBAHAN",
                      Icons.check_circle_rounded,
                      _emeraldPrimary,
                      _saveProfile,
                    ),
                  ],

                  const SizedBox(height: 32),
                  if (!_isEditing) ...[
                    _buildSectionTitle("KEAMANAN & AKSES"),

                    // Face Recognition Button
                    _buildActionButton(
                      _hasFaceRegistered
                          ? "🔄 Update Wajah"
                          : "📸 Daftar Wajah",
                      Icons.face,
                      _hasFaceRegistered ? Colors.orange : _emeraldPrimary,
                      _registerFace,
                    ),
                    const SizedBox(height: 12),

                    _buildActionButton(
                      "Ganti Password",
                      Icons.lock_outline,
                      _emeraldPrimary,
                      _showChangePasswordDialog,
                      isOutlined: true,
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      "Keluar Aplikasi",
                      Icons.logout_rounded,
                      Colors.redAccent,
                      _handleLogout,
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildAvatarSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _emeraldPrimary.withOpacity(0.2),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 55,
            backgroundColor: _emeraldPrimary.withOpacity(0.1),
            child: Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text[0].toUpperCase()
                  : "U",
              style: TextStyle(
                fontSize: 45,
                color: _emeraldPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _nameController.text,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(_email, style: TextStyle(color: Colors.grey[500], fontSize: 14)),
      ],
    );
  }

  Widget _buildInfoCard(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: _emeraldPrimary, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditInput(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _emeraldPrimary.withOpacity(0.3)),
      ),
      child: TextField(
        controller: ctrl,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _emeraldPrimary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildEditDropdown(
    String label,
    IconData icon,
    String? value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _emeraldPrimary.withOpacity(0.3)),
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        onChanged: onChanged,
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: Text(
                  e,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )
            .toList(),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _emeraldPrimary),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 12),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: Colors.grey[400],
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    bool isOutlined = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: isOutlined
          ? OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, color: color),
              label: Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: color),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            )
          : ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, color: Colors.white),
              label: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
    );
  }

  Widget _buildPrimaryButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }

  String _translateRole(String role) {
    switch (role) {
      case 'super_admin':
        return 'Super Administrator';
      case 'group_head':
        return 'Kepala Divisi';
      case 'team_head':
        return 'Kepala Tim';
      case 'sub_team_head':
        return 'Kepala Sub-Tim';
      case 'employee':
        return 'Karyawan Staff';
      default:
        return role.toUpperCase().replaceAll('_', ' ');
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

  Future<void> _handleLogout() async {
    await _supabase.auth.signOut();
    if (mounted)
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          "Ganti Password",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: "Password Baru (Min. 6 Karakter)",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: _submitChangePassword,
            style: ElevatedButton.styleFrom(backgroundColor: _emeraldPrimary),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _submitChangePassword() async {
    final pass = _passwordController.text.trim();
    if (pass.length < 6) {
      _showSnackBar("Minimal 6 karakter", Colors.orange);
      return;
    }
    try {
      // Get current user email before updating password
      final currentUser = _supabase.auth.currentUser;
      final userEmail = currentUser?.email ?? _email;

      // Update password in Supabase Auth
      await _supabase.auth.updateUser(UserAttributes(password: pass));

      // Update biometric credentials with new password
      // This ensures biometric login works after password change
      final existingCredentials = await _bioService.getCredentials();
      if (existingCredentials != null &&
          existingCredentials['email'] == userEmail) {
        await _bioService.saveCredentials(userEmail, pass);
      }

      if (mounted) {
        Navigator.pop(context);
        _passwordController.clear();
        _showSnackBar(
          "✅ Password berhasil diubah! Biometrik diperbarui.",
          Colors.green,
        );
      }
    } catch (e) {
      _showSnackBar("Gagal mengubah password.", Colors.red);
    }
  }

  // ===========================================================================
  // FACE REGISTRATION METHODS
  // ===========================================================================

  Future<void> _registerFace() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      _showSnackBar("Silakan login ulang", Colors.red);
      return;
    }

    // Show info dialog
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.face, color: _emeraldPrimary, size: 32),
            const SizedBox(width: 10),
            const Text("Daftar Wajah"),
          ],
        ),
        content: const Text(
          "Ambil foto wajah untuk verifikasi kehadiran.\n\n"
          "Pastikan:\n"
          "• Wajah terlihat jelas\n"
          "• Pencahayaan cukup\n"
          "• Tanpa kacamata/topi",
          textAlign: TextAlign.left,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _emeraldPrimary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Ambil Foto",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isRegisteringFace = true);

    final result = await _faceService.registerFace(userId: userId);

    if (mounted) {
      if (result == "Wajah berhasil didaftarkan.") {
        setState(() {
          _hasFaceRegistered = true;
          _isRegisteringFace = false;
        });
        _showSnackBar("✅ Wajah berhasil didaftarkan!", Colors.green);
      } else {
        setState(() => _isRegisteringFace = false);
        _showSnackBar(result, Colors.red);
      }
    }
  }
}
