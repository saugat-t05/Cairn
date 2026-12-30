import 'package:cairn/model/app_notification.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:cairn/view/notifications_screen.dart';
import 'package:flutter/material.dart';

/// Bell with the number of unread notifications. Opens the list.
class NotificationBell extends StatefulWidget {
  const NotificationBell({
    super.key,
    this.service = const NotificationService(),
  });

  final NotificationService service;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  // Created once, so rebuilding the dashboard doesn't reconnect.
  late final Stream<List<AppNotification>> _notifications = widget.service
      .watch();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _notifications,
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const []).where((n) => !n.read).length;
        return IconButton(
          tooltip: 'Notifications',
          color: Colors.white,
          icon: Badge.count(
            count: unread,
            isLabelVisible: unread > 0,
            backgroundColor: rust,
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => NotificationsScreen(service: widget.service),
            ),
          ),
        );
      },
    );
  }
}
