import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:smart_attendance/ui/auth/login_page.dart';
import 'package:smart_attendance/ui/dashboard/role_dispatcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isOtpSent = false;
  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  // ===========================================================================
  // LOGIKA RESET PASSWORD
  // ===========================================================================

  Future<void> _sendOtpCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnackBar("Silakan masukkan email Anda.", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      setState(() => _isOtpSent = true);
      _showSnackBar("Kode OTP telah dikirim ke email Anda.", Colors.green);
    } catch (e) {
      _showSnackBar("Gagal mengirim OTP: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtpAndUpdatePassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final newPass = _newPasswordController.text.trim();

    if (otp.isEmpty || newPass.length < 6) {
      _showSnackBar(
        "OTP wajib diisi & Password minimal 6 karakter.",
        Colors.orange,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // 1. Verifikasi OTP (Tipe recovery otomatis membuat sesi login sementara)
      await Supabase.instance.client.auth.verifyOTP(
        email: email,
        token: otp,
        type: OtpType.recovery,
      );

      // 2. Update Password ke Database
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: newPass),
      );

      // 3. Update credentials biometric dengan password baru
      // Clear old credentials first, then save new ones
      final biometricService = BiometricService();
      await biometricService.clearCredentials();
      await biometricService.saveCredentials(email, newPass);

      // 4. Logout untuk clear session
      await Supabase.instance.client.auth.signOut();

      if (mounted) {
        // Tampilkan pesan sukses
        _showSnackBar(
          "Password berhasil diperbarui! Silakan login dengan password baru.",
          Colors.green,
        );

        // Redirect ke login page, bukan dashboard
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      _showSnackBar("Gagal verifikasi: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // UI COMPONENTS (MODERN SOFT DESIGN)
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB), // Soft background
      appBar: AppBar(
        title: const Text(
          "Reset Password",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _emeraldPrimary,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Ilustrasi Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _emeraldPrimary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_reset_rounded,
                  size: 80,
                  color: _emeraldPrimary,
                ),
              ),
              const SizedBox(height: 30),

              Text(
                _isOtpSent ? "Masukkan Kode OTP" : "Lupa Password?",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _emeraldPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isOtpSent
                    ? "Silakan periksa kotak masuk email Anda."
                    : "Jangan khawatir, masukkan email Anda untuk menerima kode pemulihan.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 40),

              // Form Fields
              _buildInputField(
                controller: _emailController,
                label: "Email Terdaftar",
                icon: Icons.email_outlined,
                enabled: !_isOtpSent,
              ),

              if (_isOtpSent) ...[
                _buildInputField(
                  controller: _otpController,
                  label: "Kode OTP 6-Digit",
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                ),
                _buildInputField(
                  controller: _newPasswordController,
                  label: "Password Baru",
                  icon: Icons.lock_outline,
                  isPassword: true,
                ),
              ],

              const SizedBox(height: 30),

              // Action Button
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : (_isOtpSent
                            ? _verifyOtpAndUpdatePassword
                            : _sendOtpCode),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _emeraldPrimary,
                    elevation: 4,
                    shadowColor: _emeraldPrimary.withOpacity(0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isOtpSent ? "KONFIRMASI PASSWORD" : "KIRIM KODE OTP",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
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
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _emeraldPrimary.withOpacity(enabled ? 0.3 : 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        enabled: enabled,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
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

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Icon(
          Icons.check_circle_outline,
          color: Colors.green,
          size: 60,
        ),
        content: const Text(
          "Password Berhasil Diperbarui!\nAnda akan diarahkan ke Dashboard.",
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                // 🛡️ ARAHKAN KE ROLE DISPATCHER
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RoleDispatcher(),
                  ),
                  (route) => false,
                );
              },
              child: const Text(
                "Buka Dashboard",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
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
}
