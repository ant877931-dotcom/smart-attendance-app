import 'package:flutter/material.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:smart_attendance/core/widgets/app_button.dart';
import 'package:smart_attendance/core/widgets/app_input.dart';
import 'package:smart_attendance/core/widgets/app_card.dart';
import 'package:smart_attendance/ui/auth/forgot_password_page.dart';
import 'package:smart_attendance/ui/auth/register_page.dart';
import 'package:smart_attendance/ui/dashboard/role_dispatcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Login Page - User authentication screen
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  // Biometric Configuration
  final BiometricService _bioService = BiometricService();
  bool _canUseBiometric = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricSupport();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================
  // LOGIN & BIOMETRIC LOGIC
  // ============================================

  Future<void> _checkBiometricSupport() async {
    bool available = await _bioService.isBiometricAvailable();
    if (mounted) setState(() => _canUseBiometric = available);
  }

  Future<void> _loginWithFingerprint() async {
    final credentials = await _bioService.getCredentials();
    if (credentials == null) {
      _showError("Fitur belum aktif. Login manual dulu untuk mengaktifkan.");
      return;
    }

    bool authenticated = await _bioService.authenticate();
    if (authenticated) {
      setState(() => _isLoading = true);
      try {
        final AuthResponse res = await Supabase.instance.client.auth
            .signInWithPassword(
              email: credentials['email']!,
              password: credentials['password']!,
            );

        // Navigate to dashboard
        if (res.user != null && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const RoleDispatcher()),
          );
        }
      } on AuthException catch (e) {
        _showError("Gagal: ${e.message}");
      } catch (e) {
        _showError("Terjadi kesalahan koneksi.");
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Email dan password tidak boleh kosong");
      return;
    }

    setState(() => _isLoading = true);
    try {
      final AuthResponse res = await Supabase.instance.client.auth
          .signInWithPassword(email: email, password: password);

      // Offer biometric setup on successful login
      if (mounted && _canUseBiometric) {
        await _offerBiometricSetup(email, password);
      }

      // Navigate to dashboard
      if (res.user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const RoleDispatcher()),
        );
      }
    } on AuthException catch (e) {
      if (mounted) _showError(e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _offerBiometricSetup(String email, String password) async {
    final existing = await _bioService.getCredentials();
    // Skip if already set up with same email
    if (existing != null && existing['email'] == email) return;

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Aktifkan Sidik Jari?", textAlign: TextAlign.center),
        content: const Text(
          "Gunakan biometrik untuk masuk lebih cepat di masa mendatang.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Nanti Saja"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emeraldPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              await _bioService.saveCredentials(email, password);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Biometrik Berhasil Diaktifkan!"),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text(
              "Aktifkan",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ============================================
  // BUILD UI
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                // Logo Section
                AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Icon(
                    Icons.lock_person_rounded,
                    size: 70,
                    color: AppColors.emeraldPrimary,
                  ),
                ),
                const SizedBox(height: 30),

                // Title
                Text(
                  "SMART ATTENDANCE",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.emeraldPrimary,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  "Sistem Presensi Terintegrasi",
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 50),

                // Input Fields
                AppInputField(
                  controller: _emailController,
                  label: "Email Perusahaan",
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                AppPasswordField(controller: _passwordController),

                // Forgot Password
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ForgotPasswordPage(),
                      ),
                    ),
                    child: Text(
                      "Lupa Password?",
                      style: TextStyle(
                        color: AppColors.emeraldPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // Login Button
                AppButton(
                  text: "MASUK SEKARANG",
                  isLoading: _isLoading,
                  onPressed: _signIn,
                ),

                // Biometric Login
                if (_canUseBiometric) ...[
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          "ATAU",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[400],
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 25),
                  InkWell(
                    onTap: _isLoading ? null : _loginWithFingerprint,
                    borderRadius: BorderRadius.circular(50),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldPrimary.withOpacity(0.08),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.emeraldPrimary.withOpacity(0.2),
                        ),
                      ),
                      child: Icon(
                        Icons.fingerprint_rounded,
                        size: 45,
                        color: AppColors.emeraldPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Masuk dengan Biometrik",
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],

                const SizedBox(height: 40),

                // Register Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Belum punya akun? ",
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      ),
                      child: Text(
                        "Daftar Sekarang",
                        style: TextStyle(
                          color: AppColors.emeraldPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
