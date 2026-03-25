import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/notification_service.dart';
import 'package:intl/intl.dart';

// =============================================================================
// 1. WIDGET LONCENG (Untuk diletakkan di AppBar)
// =============================================================================
class NotificationBell extends StatelessWidget {
  final Color iconColor;
  const NotificationBell({super.key, this.iconColor = const Color(0xFF2D5A27)});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: NotificationService().streamMyNotifications(),
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];
        final unreadCount = notifications
            .where((n) => n['is_read'] == false)
            .length;

        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(
                Icons.notifications_none_rounded,
                color: iconColor,
                size: 28,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        NotificationListPage(notifications: notifications),
                  ),
                );
              },
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    unreadCount > 9 ? '9+' : unreadCount.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// =============================================================================
// 2. HALAMAN DAFTAR NOTIFIKASI (MODERN SOFT DESIGN)
// =============================================================================
class NotificationListPage extends StatelessWidget {
  final List<Map<String, dynamic>> notifications;
  const NotificationListPage({super.key, required this.notifications});

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  Widget build(BuildContext context) {
    final notifService = NotificationService();

    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: const Text(
          "Notifikasi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        elevation: 0,
        actions: [
          if (notifications.any((n) => n['is_read'] == false))
            TextButton(
              onPressed: () => _markAllAsRead(notifService),
              child: Text(
                "Tandai Dibaca",
                style: TextStyle(color: _emeraldPrimary),
              ),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];
                final bool isRead = item['is_read'] ?? false;
                final time = DateTime.parse(item['created_at']).toLocal();

                return GestureDetector(
                  onTap: () {
                    if (!isRead) notifService.markAsRead(item['id']);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isRead ? Colors.white : const Color(0xFFF1F8E9),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isRead
                            ? Colors.grey.withOpacity(0.1)
                            : _emeraldPrimary.withOpacity(0.2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isRead
                            ? Colors.grey[100]
                            : _emeraldPrimary.withOpacity(0.1),
                        child: Icon(
                          isRead
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_rounded,
                          color: isRead ? Colors.grey : _emeraldPrimary,
                        ),
                      ),
                      title: Text(
                        item['title'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isRead
                              ? FontWeight.normal
                              : FontWeight.bold,
                          color: isRead ? Colors.black87 : _emeraldPrimary,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            item['body'],
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('dd MMM, HH:mm').format(time),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _markAllAsRead(NotificationService service) {
    for (var n in notifications) {
      if (n['is_read'] == false) service.markAsRead(n['id']);
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[200],
          ),
          const SizedBox(height: 16),
          Text(
            "Belum ada notifikasi",
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
