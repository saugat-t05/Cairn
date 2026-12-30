import 'dart:async';

import 'package:cairn/model/app_notification.dart';
import 'package:cairn/model/hike_request.dart';
import 'package:cairn/model/hiker.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Loads verified hikers and sends "hike together" requests.
/// Firestore: hikers/{uid} and hikeRequests/{fromUid}_{toUid}
class CommunityService {
  const CommunityService();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  User get _user => FirebaseAuth.instance.currentUser!;

  /// Verified hikers by name, without the signed-in user. Updates by itself.
  Stream<List<Hiker>> watchVerifiedHikers() {
    final uid = _user.uid;
    return _db
        .collection('hikers')
        .where('verified', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              if (doc.id != uid) Hiker.fromMap(doc.id, doc.data()),
          ]..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ),
        );
  }

  /// Ids of the hikers the signed-in user has already sent a request to.
  Stream<Set<String>> watchRequestedIds() => _db
      .collection('hikeRequests')
      .where('fromUid', isEqualTo: _user.uid)
      .snapshots()
      .map(
        (snapshot) => {
          for (final doc in snapshot.docs)
            HikeRequest.fromMap(doc.data()).toUid,
        },
      );

  Future<void> sendRequest(Hiker hiker, {String message = ''}) async {
    final user = _user;
    final profile = await _db.collection('users').doc(user.uid).get();
    final request = HikeRequest(
      fromUid: user.uid,
      fromName: profile.data()?['name'] as String? ?? user.displayName ?? '',
      toUid: hiker.id,
      toName: hiker.name,
      message: message.trim(),
    );
    await _db.collection('hikeRequests').doc(request.id).set({
      ...request.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    // Not awaited: the request is sent, so the user should not have to wait.
    unawaited(
      const NotificationService().send(
        AppNotification.requestReceived(request),
      ),
    );
  }

  /// Requests other hikers sent to the signed-in user, by request id.
  Stream<Map<String, HikeRequest>> watchReceivedRequests() => _db
      .collection('hikeRequests')
      .where('toUid', isEqualTo: _user.uid)
      .snapshots()
      .map(
        (snapshot) => {
          for (final doc in snapshot.docs)
            doc.id: HikeRequest.fromMap(doc.data()),
        },
      );

  /// Accepts a request the signed-in user received.
  Future<void> acceptRequest(HikeRequest request) async {
    await _db.collection('hikeRequests').doc(request.id).update({
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
    });
    unawaited(
      const NotificationService().send(
        AppNotification.requestAccepted(request),
      ),
    );
  }

  /// Writes [sampleHikers] to Firestore so there is something to test with.
  Future<void> addSampleHikers() async {
    final batch = _db.batch();
    for (final hiker in sampleHikers) {
      batch.set(_db.collection('hikers').doc(hiker.id), hiker.toMap());
    }
    await batch.commit();
  }
}
