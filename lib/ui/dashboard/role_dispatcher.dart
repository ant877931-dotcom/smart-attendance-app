import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/profile_service.dart';
import 'package:smart_attendance/ui/auth/login_page.dart';
import 'package:smart_attendance/ui/employee/employee_dashboard_page.dart';
import 'package:smart_attendance/ui/super_admin/sa_dashboard.dart';
import 'package:smart_attendance/ui/group_admin/ga_dashboard.dart'; // 🛡️ Pastikan arahnya ke file yang benar

class RoleDispatcher extends StatelessWidget {
  const RoleDispatcher({super.key});

  @override
  Widget build(BuildContext context) {
    final Color emeraldPrimary = const Color(0xFF2D5A27);

    return FutureBuilder<String?>(
      future: ProfileService().fetchUserRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final rawRole = snapshot.data;
        // 🛡️ Debug: Cek role apa yang keluar dari DB
        debugPrint("DEBUG: Role terdeteksi di Dispatcher -> '$rawRole'");

        // Jika error atau null, coba lagi (mungkin RLS bermasalah)
        if (snapshot.hasError) {
          debugPrint("DEBUG: Error saat fetch role -> $snapshot.error");
        }

        // Jika role null atau error, tetap lanjut sebagai employee
        // Jangan langsung redirect ke login
        if (rawRole == null) {
          debugPrint("DEBUG: Role null, redirect ke Employee Dashboard");
          return const EmployeeDashboardPage();
        }

        final userRole = rawRole.toLowerCase().trim();

        switch (userRole) {
          case 'super_admin':
            return const SaDashboard();

          // 🏛️ Kelompok Pimpinan (Pastikan case ini cocok dengan isi DB)
          case 'division_head':
          case 'group_head': // Tambahkan ini untuk jaga-jaga
          case 'team_lead':
          case 'team_head': // Tambahkan ini untuk jaga-jaga
          case 'sub_team_lead':
          case 'sub_team_head': // Tambahkan ini untuk jaga-jaga
          case 'group_admin':
            return const GroupAdminDashboard();

          // 👷 Kelompok Staf
          case 'employee':
          case 'user':
            return const EmployeeDashboardPage();

          default:
            debugPrint(
              "⚠️ Role '$userRole' tidak dikenal, masuk ke default (Employee)",
            );
            return const EmployeeDashboardPage();
        }
      },
    );
  }
}
