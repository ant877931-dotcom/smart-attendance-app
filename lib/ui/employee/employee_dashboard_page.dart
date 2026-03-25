import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smart_attendance/ui/employee/employee_history_content.dart';
import 'package:smart_attendance/ui/employee/employee_home_content.dart';
import 'package:smart_attendance/ui/common/profile_screen.dart';
import 'package:smart_attendance/ui/common/notification_bell.dart';
import 'package:smart_attendance/ui/employee/leave_request_page.dart';

class EmployeeDashboardPage extends StatefulWidget {
  const EmployeeDashboardPage({super.key});

  @override
  State<EmployeeDashboardPage> createState() => _EmployeeDashboardPageState();
}

class _EmployeeDashboardPageState extends State<EmployeeDashboardPage> {
  int _selectedIndex = 0;

  // Warna Tema Emerald
  final Color _emeraldPrimary = const Color(0xFF2D5A27);
  final Color _accentGold = const Color(0xFFE9C46A);

  // Daftar Halaman
  final List<Widget> _pages = [
    const EmployeeHomeContent(), // Index 0: Absen GPS
    const EmployeeHistoryContent(), // Index 1: Riwayat
    const ProfileScreen(), // Index 2: Profil
  ];

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),

      // --- APPBAR MODERN & CLEAN ---
      appBar: _selectedIndex == 2
          ? null // Sembunyikan AppBar bawaan jika di tab Profil (ProfileScreen punya AppBar sendiri)
          : AppBar(
              title: Text(
                _selectedIndex == 0 ? 'Absensi Karyawan' : 'Riwayat Kehadiran',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              centerTitle: true,
              backgroundColor: Colors.white,
              foregroundColor: _emeraldPrimary,
              elevation: 0,
              automaticallyImplyLeading: false,
              actions: [
                // Lonceng Notifikasi Emerald
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: NotificationBell(iconColor: _emeraldPrimary),
                ),
              ],
              // Garis pembatas halus di bawah AppBar
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1.0),
                child: Container(
                  color: Colors.grey.withOpacity(0.1),
                  height: 1.0,
                ),
              ),
            ),

      // IndexedStack menjaga agar posisi scroll halaman tidak hilang
      body: IndexedStack(index: _selectedIndex, children: _pages),

      // --- TOMBOL AJUKAN IZIN (FAB) ---
      // Hanya muncul di tab Absen (index 0)
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => LeaveRequestPage()),
                );
              },
              backgroundColor: _accentGold,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              icon: const Icon(Icons.note_add_rounded, color: Colors.black87),
              label: const Text(
                "Ajukan Izin",
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            )
          : null,

      // --- BOTTOM NAVIGATION BAR (SOFT CURVY) ---
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              indicatorColor: _emeraldPrimary.withOpacity(0.1),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _emeraldPrimary,
                  );
                }
                return TextStyle(fontSize: 12, color: Colors.grey[500]);
              }),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return IconThemeData(color: _emeraldPrimary, size: 28);
                }
                return IconThemeData(color: Colors.grey[400], size: 24);
              }),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onItemTapped,
              backgroundColor: Colors.transparent,
              elevation: 0,
              height: 75,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.location_on_outlined),
                  selectedIcon: Icon(Icons.location_on_rounded),
                  label: 'Absen',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: 'Riwayat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
