/// A "hike together" request, stored at `hikeRequests/{fromUid}_{toUid}`.
///
/// The id is built from both users, so one hiker can only have one request
/// to the same person.
///
/// Firestore fields:
///   fromUid (string), fromName (string), toUid (string), toName (string),
///   message (string), status (string: pending | accepted), createdAt (server timestamp)
class HikeRequest {
  const HikeRequest({
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    this.message = '',
    this.status = 'pending',
  });

  final String fromUid;
  final String fromName;
  final String toUid;
  final String toName;
  final String message;
  final String status;

  String get id => '${fromUid}_$toUid';

  bool get isPending => status == 'pending';

  factory HikeRequest.fromMap(Map<String, dynamic> map) => HikeRequest(
    fromUid: map['fromUid'] as String? ?? '',
    fromName: map['fromName'] as String? ?? '',
    toUid: map['toUid'] as String? ?? '',
    toName: map['toName'] as String? ?? '',
    message: map['message'] as String? ?? '',
    status: map['status'] as String? ?? 'pending',
  );

  Map<String, dynamic> toMap() => {
    'fromUid': fromUid,
    'fromName': fromName,
    'toUid': toUid,
    'toName': toName,
    'message': message,
    'status': status,
  };
}
