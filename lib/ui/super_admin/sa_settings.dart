import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:smart_attendance/core/services/profile_service.dart';

class SaSettings extends StatefulWidget {
  const SaSettings({super.key});

  @override
  State<SaSettings> createState() => _SaSettingsState();
}

class _SaSettingsState extends State<SaSettings> {
  final _apiKeyController = TextEditingController();
  final _storage = const FlutterSecureStorage();

  bool _isLoading = true;
  String? _userName;

  // Warna Tema Emerald
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _creamBg = const Color(0xFFFBFBFB);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final key = await _storage.read(key: 'gemini_api_key');
    final userProfile = await ProfileService().fetchUserProfile();

    if (mounted) {
      setState(() {
        if (key != null) _apiKeyController.text = key;
        _userName = userProfile?['full_name'] ?? 'Super Admin';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      _showSnackBar("API Key tidak boleh kosong!", Colors.redAccent);
      return;
    }

    await _storage.write(key: 'gemini_api_key', value: key);
    if (mounted) {
      _showSnackBar("Konfigurasi AI berhasil diperbarui!", _emeraldPrimary);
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: _emeraldPrimary));
    }

    return Scaffold(
      backgroundColor: _creamBg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Header
            Text(
              "Halo, $_userName!",
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Kelola konfigurasi sistem dan integrasi AI Anda di sini.",
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),

            const SizedBox(height: 32),
            const Divider(height: 1),
            const SizedBox(height: 32),

            _buildSectionTitle("INTEGRASI GEMINI AI"),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(20),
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
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "API Key ini mengaktifkan S.A.R.A (Chatbot Analisis Data). Pastikan Key tetap rahasia.",
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _apiKeyController,
                    obscureText: true,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                    decoration: InputDecoration(
                      labelText: "Gemini API Key",
                      labelStyle: TextStyle(
                        color: _emeraldPrimary,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.vpn_key_rounded,
                        color: _emeraldPrimary,
                      ),
                      filled: true,
                      fillColor: _creamBg,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: Colors.grey.withOpacity(0.1),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: _emeraldPrimary,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _saveApiKey,
                      icon: const Icon(
                        Icons.save_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: const Text(
                        "SIMPAN KONFIGURASI",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _emeraldPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            _buildSectionTitle("BANTUAN & PANDUAN"),
            const SizedBox(height: 16),

            _buildGuideCard(
              "Dapatkan API Key",
              "Buka Google AI Studio untuk membuat key baru.",
              Icons.open_in_new_rounded,
              () {
                /* TODO: Launch URL */
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: Colors.grey[400],
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildGuideCard(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
