import 'package:flutter/material.dart';
import 'package:smart_attendance/ui/employee/employee_dashboard_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_attendance/core/services/profile_service.dart';

// Import Dashboard Utama
import 'package:smart_attendance/ui/super_admin/sa_dashboard.dart';
import 'package:smart_attendance/ui/group_admin/ga_dashboard.dart';
import 'package:smart_attendance/ui/auth/login_page.dart';

class RoleWrapper extends StatelessWidget {
  const RoleWrapper({super.key});

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: ProfileService().fetchUserRole(),
      builder: (context, snapshot) {
        // 1. STATE: LOADING (Desain Bersih & Emerald)
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: _emeraldPrimary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Memverifikasi Akses...",
                    style: TextStyle(
                      color: _emeraldPrimary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // 2. STATE: ERROR ATAU ROLE TIDAK DITEMUKAN
        if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
          return _buildErrorState(context);
        }

        final String userRole = snapshot.data!;
        debugPrint("Auth Success: Role Terdeteksi -> $userRole");

        //

        // 3. PINTU GERBANG: PEMBAGI HALAMAN BERDASARKAN HIERARKI
        switch (userRole) {
          // LEVEL 1: SUPER ADMIN
          case 'super_admin':
            return const SaDashboard();

          // LEVEL 2, 3, & 4: MANAGEMENT GROUP (Universal Routing)
          // Ketiganya diarahkan ke dashboard manajemen yang sama karena tugasnya identik
          case 'group_head': // Kepala Divisi
          case 'team_head': // Kepala Tim
          case 'sub_team_head': // Kepala Sub-Tim
          case 'group_admin': // Legacy/Kompatibilitas lama
            return const GroupAdminDashboard();

          // LEVEL 5: STAFF / KARYAWAN
          case 'employee':
          case 'user': // Fallback untuk role user biasa
            return const EmployeeDashboardPage();

          default:
            // Jika role tidak dikenali, arahkan ke dashboard karyawan sebagai pengaman
            return const EmployeeDashboardPage();
        }
      },
    );
  }

  // --- WIDGET ERROR STATE (MODERN & CURVY) ---
  Widget _buildErrorState(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: Colors.redAccent,
                  size: 60,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "Akses Gagal",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                "Sistem gagal mengenali identitas Anda.\nSilakan coba login kembali.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], height: 1.5),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _emeraldPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();
                    // Dispatcher akan otomatis melempar ke LoginPage karena auth berubah
                  },
                  child: const Text(
                    "LOGOUT & COBA LAGI",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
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
}
