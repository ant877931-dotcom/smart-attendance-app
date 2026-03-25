import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/auth_service.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:smart_attendance/ui/dashboard/role_dispatcher.dart';
import 'package:smart_attendance/utils/validation_utils.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // Form Key
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _tokenController = TextEditingController();
  final _umurController = TextEditingController();

  // Selections
  String? _selectedJK;
  String? _selectedPendidikan;
  String? _selectedStatus;

  // Data Lists (Sesuaikan dengan opsi yang ada di Filter Laporan Maudy)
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

  bool _isLoading = false;
  final AuthService _authService = AuthService();
  final BiometricService _bioService = BiometricService();

  // Emerald Colors (Branding Konsisten dengan Dashboard Maudy)
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _emeraldDark = const Color(0xFF1B4332);

  // ===========================================================================
  // LOGIKA PENDAFTARAN
  // ===========================================================================

  Future<void> _handleRegister() async {
    // 1. Validasi Input menggunakan Form
    if (!_formKey.currentState!.validate()) {
      _showSnackBar('Mohon periksa kembali data Anda, ada yang belum valid.', Colors.redAccent);
      return;
    }
    
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();
    final token = _tokenController.text.trim().toUpperCase();
    final umurText = _umurController.text.trim();

    setState(() => _isLoading = true);

    // 2. Kirim ke AuthService (Pastikan AuthService sudah menggunakan .eq('token', ...))
    final String? error = await _authService.signUpWithToken(
      email: email,
      password: password,
      fullName: name,
      tokenInput: token,
      umur: int.tryParse(umurText) ?? 0,
      jenisKelamin: _selectedJK!,
      pendidikan: _selectedPendidikan!,
      statusPernikahan: _selectedStatus!,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        // Berhasil: Tawarkan Biometrik
        await _offerBiometricActivation(email, password);
      } else {
        // Gagal: Biasanya karena 'Column token_code not found' atau 'Token Invalid'
        _showSnackBar(error, Colors.redAccent);
      }
    }
  }

  // ===========================================================================
  // UI BUILDERS
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: Form(
        key: _formKey,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              backgroundColor: Colors.white,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  "Pendaftaran Akun",
                  style: TextStyle(
                    color: _emeraldDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                centerTitle: true,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    _buildInputField(
                      controller: _tokenController,
                      label: "KODE TOKEN PENDAFTARAN",
                      icon: Icons.token_rounded,
                      isToken: true,
                      validator: (v) => ValidationUtils.notEmpty(v, fieldName: "Token"),
                    ),
                    _buildInputField(
                      controller: _nameController,
                      label: "Nama Lengkap",
                      icon: Icons.person_outline_rounded,
                      validator: (v) => ValidationUtils.notEmpty(v, fieldName: "Nama Lengkap"),
                    ),
                    _buildInputField(
                      controller: _umurController,
                      label: "Umur (Tahun)",
                      icon: Icons.cake_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) => ValidationUtils.number(v, fieldName: "Umur"),
                    ),
                    _buildDropdownField(
                      label: "Jenis Kelamin",
                      icon: Icons.wc_rounded,
                      value: _selectedJK,
                      items: _listJK,
                      onChanged: (v) => setState(() => _selectedJK = v),
                      validator: (v) => ValidationUtils.notEmpty(v, fieldName: "Jenis Kelamin"),
                    ),
                    _buildDropdownField(
                      label: "Pendidikan",
                      icon: Icons.school_outlined,
                      value: _selectedPendidikan,
                      items: _listPendidikan,
                      onChanged: (v) => setState(() => _selectedPendidikan = v),
                      validator: (v) => ValidationUtils.notEmpty(v, fieldName: "Pendidikan"),
                    ),
                    _buildDropdownField(
                      label: "Status Pernikahan",
                      icon: Icons.favorite_border_rounded,
                      value: _selectedStatus,
                      items: _listStatus,
                      onChanged: (v) => setState(() => _selectedStatus = v),
                      validator: (v) => ValidationUtils.notEmpty(v, fieldName: "Status Pernikahan"),
                    ),
                    _buildInputField(
                      controller: _emailController,
                      label: "Email Aktif",
                      icon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: ValidationUtils.email,
                    ),
                    _buildInputField(
                      controller: _passwordController,
                      label: "Password",
                      icon: Icons.lock_person_outlined,
                      isPassword: true,
                      validator: ValidationUtils.password,
                    ),
                    const SizedBox(height: 32),
                    _buildSubmitButton(),
                    const SizedBox(height: 20),
                    _buildLoginLink(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: _emeraldPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                "DAFTAR SEKARANG",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool isToken = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        textCapitalization: isToken
            ? TextCapitalization.characters
            : TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _emeraldPrimary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _emeraldPrimary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text("Sudah punya akun? ", style: TextStyle(color: Colors.grey[600])),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Text(
            "Masuk",
            style: TextStyle(
              color: _emeraldPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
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

  void _navigateToHome() => Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (c) => const RoleDispatcher()),
    (r) => false,
  );

  Future<void> _offerBiometricActivation(String email, String password) async {
    bool available = await _bioService.isBiometricAvailable();
    if (!available) {
      _navigateToHome();
      return;
    }
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Icon(
          Icons.fingerprint_rounded,
          size: 50,
          color: _emeraldPrimary,
        ),
        content: const Text(
          "Berhasil mendaftar! Aktifkan sidik jari untuk login lebih cepat?",
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToHome();
            },
            child: const Text("NANTI"),
          ),
          ElevatedButton(
            onPressed: () async {
              await _bioService.saveCredentials(email, password);
              if (mounted) {
                Navigator.pop(context);
                _navigateToHome();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: _emeraldPrimary),
            child: const Text("AKTIFKAN"),
          ),
        ],
      ),
    );
  }
}
