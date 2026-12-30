import 'package:cairn/model/app_notification.dart';
import 'package:cairn/model/hike_request.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';

import 'settings.dart';

/// Every notification of the signed-in user, newest first, updated live.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.service = const NotificationService(),
    this.community = const CommunityService(),
  });

  final NotificationService service;
  final CommunityService community;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final Stream<List<AppNotification>> _notifications = widget.service
      .watch();

  late final Stream<Map<String, HikeRequest>> _requests = widget.community
      .watchReceivedRequests();

  /// Requests being accepted right now, so the button cannot be hit twice.
  final _accepting = <String>{};

  Future<void> _accept(
    HikeRequest request,
    AppNotification notification,
  ) async {
    setState(() => _accepting.add(request.id));
    try {
      await widget.community.acceptRequest(request);
      if (!notification.read) await _markRead([notification]);
    } catch (_) {
      _showMessage('Could not accept the request. Please try again.');
    } finally {
      if (mounted) setState(() => _accepting.remove(request.id));
    }
  }

  Future<void> _markRead(List<AppNotification> notifications) async {
    try {
      await widget.service.markRead(notifications);
    } catch (_) {
      _showMessage('Could not mark as read. Please try again.');
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: ink,
        centerTitle: true,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SettingsPage())),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: StreamBuilder<List<AppNotification>>(
              stream: _notifications,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _Message('Could not load your notifications.');
                }
                final notifications = snapshot.data;
                if (notifications == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: forest),
                  );
                }
                if (notifications.isEmpty) {
                  return const _Message('No notifications yet.');
                }
                return StreamBuilder<Map<String, HikeRequest>>(
                  stream: _requests,
                  builder: (context, requests) =>
                      _buildList(notifications, requests.data ?? const {}),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    List<AppNotification> notifications,
    Map<String, HikeRequest> requests,
  ) {
    final list = ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      itemCount: notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final notification = notifications[index];
        return _NotificationCard(
          notification: notification,
          onTap: notification.read ? null : () => _markRead([notification]),
          action: notification.type == NotificationType.hikeRequest
              ? _buildRequestAction(
                  requests[notification.requestId],
                  notification,
                )
              : null,
        );
      },
    );
    if (notifications.every((n) => n.read)) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextButton(
            onPressed: () => _markRead(notifications),
            style: TextButton.styleFrom(foregroundColor: forest),
            child: const Text('Mark all as read'),
          ),
        ),
        Expanded(child: list),
      ],
    );
  }

  /// An Accept button, or "Accepted". Nothing until the request has loaded.
  Widget? _buildRequestAction(
    HikeRequest? request,
    AppNotification notification,
  ) {
    if (request == null) return null;
    if (!request.isPending) {
      return const Text(
        'Accepted',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: moss,
        ),
      );
    }
    return FilledButton(
      onPressed: _accepting.contains(request.id)
          ? null
          : () => _accept(request, notification),
      style: FilledButton.styleFrom(backgroundColor: forest),
      child: const Text('Accept'),
    );
  }
}

/// "Just now", "5 min ago", "3 h ago", "2 d ago" or a date.
String timeAgo(DateTime? time, {DateTime? now}) {
  if (time == null) return 'Just now';
  final age = (now ?? DateTime.now()).difference(time);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes} min ago';
  if (age.inDays < 1) return '${age.inHours} h ago';
  if (age.inDays < 7) return '${age.inDays} d ago';
  return '${time.day}/${time.month}/${time.year}';
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text, style: const TextStyle(color: Colors.black54)),
  );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    this.onTap,
    this.action,
  });

  final AppNotification notification;
  final VoidCallback? onTap;
  final Widget? action;

  IconData get _icon => switch (notification.type) {
    NotificationType.hikeRequest => Icons.hiking,
    NotificationType.requestAccepted => Icons.handshake_outlined,
    NotificationType.badgeEarned => Icons.emoji_events_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fieldFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: fieldBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_icon, color: forest),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    if (notification.body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        notification.body,
                        style: const TextStyle(fontSize: 14, color: ink),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      timeAgo(notification.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    if (action != null) ...[
                      const SizedBox(height: 8),
                      action!,
                    ],
                  ],
                ),
              ),
              if (!notification.read)
                const Icon(
                  Icons.circle,
                  size: 10,
                  color: flame,
                  semanticLabel: 'Unread',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
