import 'package:cairn/model/hike_request.dart';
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

  /// Tells the receiver that someone wants to hike with them.
  factory AppNotification.requestReceived(HikeRequest request) =>
      AppNotification(
        id: 'request_${request.id}',
        toUid: request.toUid,
        type: NotificationType.hikeRequest,
        title: '${_nameOr(request.fromName)} wants to hike with you',
        body: request.message,
        requestId: request.id,
      );

  /// Tells the sender that their request was accepted.
  factory AppNotification.requestAccepted(HikeRequest request) =>
      AppNotification(
        id: 'accepted_${request.id}',
        toUid: request.fromUid,
        type: NotificationType.requestAccepted,
        title: '${_nameOr(request.toName)} accepted your hike request',
        requestId: request.id,
      );

  /// Tells the user that they earned a badge.
  factory AppNotification.badgeEarned({
    required String uid,
    required String badgeId,
  }) => AppNotification(
    id: 'badge_${uid}_$badgeId',
    toUid: uid,
    type: NotificationType.badgeEarned,
    title: 'You earned a badge!',
    body: _badgeNames[badgeId] ?? badgeId.replaceAll('_', ' '),
  );

  static String _nameOr(String name) =>
      name.trim().isEmpty ? 'A hiker' : name.trim();

  /// Names of the badges saved in `users/{uid}.badges`.
  static const _badgeNames = {
    'first_hike': 'First Steps',
    'distance_10km': '10 km Explorer',
    'distance_100km': '100 km Legend',
  };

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
