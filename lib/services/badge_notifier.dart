import 'dart:async';

import 'package:cairn/model/app_notification.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Watches `users/{uid}.badges` (badge id -> time earned) and sends a
/// notification for every badge that is added while the app is open.
class BadgeNotifier {
  BadgeNotifier({
    required this.uid,
    this.notifications = const NotificationService(),
  });

  final String uid;
  final NotificationService notifications;

  StreamSubscription<Object?>? _subscription;
  Set<String>? _known;

  void start() {
    _subscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (doc) {
            // Missing while offline with nothing cached: tells us nothing.
            if (doc.exists) update(doc.data()!);
          },
          onError: (Object e) => debugPrint('Could not watch badges: $e'),
        );
  }

  /// Compares the user's badges with the ones seen before. The first call
  /// only remembers them, because those were earned earlier.
  @visibleForTesting
  void update(Map<String, dynamic> userData) {
    final raw = userData['badges'];
    final earned = {if (raw is Map) ...raw.keys.cast<String>()};
    final added = earned.difference(_known ?? earned);
    _known = {...?_known, ...earned};
    for (final badgeId in added) {
      unawaited(
        notifications.send(
          AppNotification.badgeEarned(uid: uid, badgeId: badgeId),
        ),
      );
    }
  }

  void stop() => _subscription?.cancel();
}
