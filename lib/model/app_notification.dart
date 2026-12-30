import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType { hikeRequest, requestAccepted, badgeEarned }

/// One entry in the notifications list, stored at `notifications/{id}`.
///
/// The id is built from what happened, so the same event can never show up
/// twice.
///
/// Firestore fields:
///   toUid (string), type (string: a [NotificationType] name),
///   title (string), body (string), requestId (string, hike requests only),
///   read (bool), createdAt (server timestamp)
class AppNotification {
  const AppNotification({
    required this.id,
    required this.toUid,
    required this.type,
    required this.title,
    this.body = '',
    this.requestId = '',
    this.read = false,
    this.createdAt,
  });

  final String id;
  final String toUid;
  final NotificationType type;
  final String title;
  final String body;

  /// The `hikeRequests` document this is about. Empty for badges.
  final String requestId;
  final bool read;

  /// Null for a moment after saving, until the server fills it in.
  final DateTime? createdAt;

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) =>
      AppNotification(
        id: id,
        toUid: map['toUid'] as String? ?? '',
        type:
            NotificationType.values.asNameMap()[map['type']] ??
            NotificationType.hikeRequest,
        title: map['title'] as String? ?? '',
        body: map['body'] as String? ?? '',
        requestId: map['requestId'] as String? ?? '',
        read: map['read'] as bool? ?? false,
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      );

  /// Everything except createdAt, which the server sets.
  Map<String, dynamic> toMap() => {
    'toUid': toUid,
    'type': type.name,
    'title': title,
    'body': body,
    'requestId': requestId,
    'read': read,
  };
}
