import 'package:flutter/material.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

/// ============================================================
/// Audit Logs Page - View all system activities
/// ============================================================
class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({super.key});

  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  // Sample audit logs - in real app, fetch from database
  final List<Map<String, dynamic>> _auditLogs = [
    {
      'id': 1,
      'action': 'LOGIN',
      'user': 'Ahmad Fauzi',
      'detail': 'Login berhasil',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 5)),
      'ip': '192.168.1.1',
    },
    {
      'id': 2,
      'action': 'CHECK_IN',
      'user': 'Budi Santoso',
      'detail': 'Absensi masuk - Pengajian Umum',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 15)),
      'ip': '192.168.1.2',
    },
    {
      'id': 3,
      'action': 'CHECK_OUT',
      'user': 'Budi Santoso',
      'detail': 'Absensi keluar - Pengajian Umum',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 30)),
      'ip': '192.168.1.2',
    },
    {
      'id': 4,
      'action': 'CREATE_ACTIVITY',
      'user': 'Admin Masjid',
      'detail': 'Membuat kegiatan baru: Pengajian Malam Minggu',
      'timestamp': DateTime.now().subtract(const Duration(hours: 1)),
      'ip': '192.168.1.3',
    },
    {
      'id': 5,
      'action': 'LEAVE_REQUEST',
      'user': 'Siti Aminah',
      'detail': 'Mengajukan izin sakit',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
      'ip': '192.168.1.4',
    },
    {
      'id': 6,
      'action': 'APPROVE_LEAVE',
      'user': 'Admin Masjid',
      'detail': 'Menyetujui izin: Siti Aminah',
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'ip': '192.168.1.3',
    },
    {
      'id': 7,
      'action': 'UPDATE_PROFILE',
      'user': 'Ahmad Fauzi',
      'detail': 'Mengubah nomor telepon',
      'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
      'ip': '192.168.1.1',
    },
    {
      'id': 8,
      'action': 'QR_SCAN',
      'user': 'Budi Santoso',
      'detail': 'Memindai QR Code',
      'timestamp': DateTime.now().subtract(const Duration(hours: 6)),
      'ip': '192.168.1.2',
    },
  ];

  String _selectedFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Aktivitas'),
        backgroundColor: AppColors.emeraldPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          _buildFilterChips(),

          // Audit logs list
          Expanded(child: _buildLogsList()),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      'ALL',
      'LOGIN',
      'CHECK_IN',
      'CHECK_OUT',
      'ACTIVITY',
      'LEAVE',
    ];

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: FilterChip(
              label: Text(_getFilterLabel(filter)),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = filter;
                });
              },
              selectedColor: AppColors.emeraldPrimary.withOpacity(0.2),
              checkmarkColor: AppColors.emeraldPrimary,
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getFilterLabel(String filter) {
    switch (filter) {
      case 'ALL':
        return 'Semua';
      case 'LOGIN':
        return 'Login';
      case 'CHECK_IN':
        return 'Masuk';
      case 'CHECK_OUT':
        return 'Keluar';
      case 'ACTIVITY':
        return 'Activity';
      case 'LEAVE':
        return 'Izin';
      default:
        return filter;
    }
  }

  Widget _buildLogsList() {
    final filteredLogs = _auditLogs.where((log) {
      if (_selectedFilter == 'ALL') return true;
      return log['action'].toString().contains(_selectedFilter);
    }).toList();

    if (filteredLogs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(
              'Tidak ada log aktivitas',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredLogs.length,
      itemBuilder: (context, index) {
        final log = filteredLogs[index];
        return _buildLogCard(log);
      },
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final action = log['action'] as String;
    final timestamp = log['timestamp'] as DateTime;

    Color actionColor;
    IconData actionIcon;

    switch (action) {
      case 'LOGIN':
        actionColor = AppColors.info;
        actionIcon = Icons.login;
        break;
      case 'CHECK_IN':
        actionColor = AppColors.success;
        actionIcon = Icons.arrow_forward;
        break;
      case 'CHECK_OUT':
        actionColor = AppColors.warning;
        actionIcon = Icons.arrow_back;
        break;
      case 'CREATE_ACTIVITY':
      case 'UPDATE_ACTIVITY':
        actionColor = AppColors.emeraldPrimary;
        actionIcon = Icons.event;
        break;
      case 'LEAVE_REQUEST':
      case 'APPROVE_LEAVE':
      case 'REJECT_LEAVE':
        actionColor = AppColors.info;
        actionIcon = Icons.event_busy;
        break;
      case 'UPDATE_PROFILE':
        actionColor = AppColors.textSecondary;
        actionIcon = Icons.person;
        break;
      case 'QR_SCAN':
        actionColor = AppColors.emeraldPrimary;
        actionIcon = Icons.qr_code;
        break;
      default:
        actionColor = AppColors.textSecondary;
        actionIcon = Icons.info;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: actionColor.withOpacity(0.1),
                  child: Icon(actionIcon, color: actionColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log['user'] as String? ?? 'Unknown',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _formatTimestamp(timestamp),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: actionColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    action,
                    style: TextStyle(
                      color: actionColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.description,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    log['detail'] as String? ?? '',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.computer, size: 16, color: AppColors.textHint),
                const SizedBox(width: 8),
                Text(
                  'IP: ${log['ip'] ?? 'Unknown'}',
                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam yang lalu';
    } else {
      return '${diff.inDays} hari yang lalu';
    }
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Log'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Semua'),
                leading: Radio<String>(
                  value: 'ALL',
                  groupValue: _selectedFilter,
                  onChanged: (value) {
                    setState(() => _selectedFilter = value!);
                    Navigator.pop(context);
                  },
                ),
              ),
              ListTile(
                title: const Text('Login'),
                leading: Radio<String>(
                  value: 'LOGIN',
                  groupValue: _selectedFilter,
                  onChanged: (value) {
                    setState(() => _selectedFilter = value!);
                    Navigator.pop(context);
                  },
                ),
              ),
              ListTile(
                title: const Text('Absensi'),
                leading: Radio<String>(
                  value: 'CHECK',
                  groupValue: _selectedFilter,
                  onChanged: (value) {
                    setState(() => _selectedFilter = value!);
                    Navigator.pop(context);
                  },
                ),
              ),
              ListTile(
                title: const Text('Izin'),
                leading: Radio<String>(
                  value: 'LEAVE',
                  groupValue: _selectedFilter,
                  onChanged: (value) {
                    setState(() => _selectedFilter = value!);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }
}
