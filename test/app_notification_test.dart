import 'package:cairn/model/app_notification.dart';
import 'package:cairn/model/hike_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const request = HikeRequest(
    fromUid: 'me',
    fromName: 'Sita',
    toUid: 'maya',
    toName: 'Maya',
    message: 'Shivapuri on Saturday?',
  );

  test('a new request notifies the receiver', () {
    final n = AppNotification.requestReceived(request);
    expect(n.toUid, 'maya');
    expect(n.title, 'Sita wants to hike with you');
    expect(n.body, 'Shivapuri on Saturday?');
    expect(n.requestId, 'me_maya');
    expect(n.read, isFalse);
  });

  test('an accepted request notifies the sender', () {
    final n = AppNotification.requestAccepted(request);
    expect(n.toUid, 'me');
    expect(n.title, 'Maya accepted your hike request');
  });

  test('a sender without a name is called a hiker', () {
    final n = AppNotification.requestReceived(
      const HikeRequest(fromUid: 'a', fromName: ' ', toUid: 'b', toName: 'B'),
    );
    expect(n.title, 'A hiker wants to hike with you');
  });

  test('a badge has one id per user and shows its name', () {
    final n = AppNotification.badgeEarned(uid: 'me', badgeId: 'first_hike');
    expect(n.id, 'badge_me_first_hike');
    expect(n.toUid, 'me');
    expect(n.body, 'First Steps');
  });

  test('toMap and fromMap keep every field', () {
    final n = AppNotification.requestReceived(request);
    expect(AppNotification.fromMap(n.id, n.toMap()).toMap(), n.toMap());
  });
}
