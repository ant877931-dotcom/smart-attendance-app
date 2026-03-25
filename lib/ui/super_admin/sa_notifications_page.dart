import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class SaNotificationsPage extends StatefulWidget {
  const SaNotificationsPage({super.key});

  @override
  State<SaNotificationsPage> createState() => _SaNotificationsPageState();
}

class _SaNotificationsPageState extends State<SaNotificationsPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  // --- TEMA WARNA SOFT CURVY EMERALD ---
  final Color _creamBg = const Color(0xFFFBFBFB);
  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      // Mengambil 20 aktivitas presensi terbaru sebagai log notifikasi
      final data = await _supabase
          .from('attendance')
          .select('*, user_profiles(full_name)')
          .order('check_in_time', ascending: false)
          .limit(20);

      if (mounted) {
        setState(() {
          _notifications = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching notifications: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creamBg,
      appBar: AppBar(
        title: const Text(
          "Notifikasi Aktivitas",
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
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : RefreshIndicator(
              onRefresh: _fetchNotifications,
              color: _emeraldPrimary,
              child: _notifications.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        return _buildNotificationItem(_notifications[index]);
                      },
                    ),
            ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> item) {
    final String name = item['user_profiles']?['full_name'] ?? 'Staff';
    final DateTime time = DateTime.parse(item['check_in_time']).toLocal();
    final String status = item['status']?.toString().toLowerCase() ?? 'present';

    // Logika Warna Aksen berdasarkan status presensi
    Color statusColor = _emeraldPrimary;
    if (status == 'late') statusColor = Colors.orange[800]!;
    if (status == 'absent') statusColor = Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.notifications_active_rounded,
            color: statusColor,
            size: 20,
          ),
        ),
        title: RichText(
          text: TextSpan(
            style: const TextStyle(color: Colors.black87, fontSize: 14),
            children: [
              TextSpan(
                text: name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: " telah melakukan presensi."),
            ],
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            DateFormat('dd MMM, HH:mm').format(time),
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: Colors.grey[300]),
        onTap: () {
          // Aksi jika notifikasi ditekan (misal: buka detail absensi)
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_off_outlined,
              size: 48,
              color: Colors.grey[300],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Belum ada notifikasi baru",
            style: TextStyle(
              color: Colors.grey[400],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
