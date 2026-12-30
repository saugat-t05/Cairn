import 'package:cairn/model/app_notification.dart';
import 'package:cairn/view/settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Creates and reads in-app notifications.
/// Firestore: notifications/{id}
class NotificationService {
  const NotificationService();

  CollectionReference<Map<String, dynamic>> get _notifications =>
      FirebaseFirestore.instance.collection('notifications');

  /// Saves [notification], unless its receiver turned notifications off.
  ///
  /// Never throws: a request or badge must still count when the notification
  /// about it could not be saved.
  Future<void> send(AppNotification notification) async {
    try {
      final settings = await SettingsService.loadFor(notification.toUid);
      if (!settings.inApp) return;
      await _notifications.doc(notification.id).set({
        ...notification.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Could not send notification: $e');
    }
  }

  /// The signed-in user's notifications, newest first. Updates by itself.
  Stream<List<AppNotification>> watch() => _notifications
      .where('toUid', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
      .snapshots()
      .map(
        (snapshot) => newestFirst([
          for (final doc in snapshot.docs)
            AppNotification.fromMap(doc.id, doc.data()),
        ]),
      );

  Future<void> markRead(Iterable<AppNotification> notifications) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final n in notifications) {
      if (!n.read) batch.update(_notifications.doc(n.id), {'read': true});
    }
    await batch.commit();
  }
}

/// Sorted here and not in the query, which would need a Firestore index.
/// A notification without a time was only just created, so it goes on top.
List<AppNotification> newestFirst(List<AppNotification> notifications) {
  return [...notifications]..sort((a, b) {
    final aTime = a.createdAt;
    final bTime = b.createdAt;
    if (aTime == null || bTime == null) {
      return (aTime == null ? 0 : 1) - (bTime == null ? 0 : 1);
    }
    return bTime.compareTo(aTime);
  });
}
