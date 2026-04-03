import 'package:flutter/material.dart';

import '../../services/in_app_notification_service.dart';
import '../../widgets/app_shell.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.notificationService,
  });

  final InAppNotificationService notificationService;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.notificationService.markAllAsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Notifications',
      currentIndex: 3,
      child: AnimatedBuilder(
        animation: widget.notificationService,
        builder: (context, _) {
          final notifications = widget.notificationService.notifications;
          if (notifications.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No notifications yet. Your booking confirmations will appear here.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: notification.isRead
                        ? null
                        : const Color(0xFFB07A4D),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: notification.isRead ? null : Colors.white,
                    ),
                  ),
                  title: Text(notification.title),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(notification.message),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
