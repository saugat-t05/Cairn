import 'package:cairn/model/app_notification.dart';
import 'package:cairn/services/badge_notifier.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNotificationService extends NotificationService {
  FakeNotificationService();

  final sent = <String>[];

  @override
  Future<void> send(AppNotification notification) async =>
      sent.add(notification.id);
}

void main() {
  late FakeNotificationService service;
  late BadgeNotifier notifier;

  setUp(() {
    service = FakeNotificationService();
    notifier = BadgeNotifier(uid: 'me', notifications: service);
  });

  Map<String, dynamic> badges(List<String> ids) => {
    'badges': {for (final id in ids) id: null},
  };

  test('a new badge sends one notification', () {
    notifier.update({'name': 'Me'});
    notifier.update(badges(['first_hike']));
    notifier.update(badges(['first_hike']));
    expect(service.sent, ['badge_me_first_hike']);
  });

  test('two badges from one hike send two notifications', () {
    notifier.update({});
    notifier.update(badges(['first_hike', 'distance_10km']));
    expect(service.sent, ['badge_me_first_hike', 'badge_me_distance_10km']);
  });

  test('badges earned before the app was opened are not announced', () {
    notifier.update(badges(['first_hike']));
    expect(service.sent, isEmpty);
    notifier.update(badges(['first_hike', 'distance_10km']));
    expect(service.sent, ['badge_me_distance_10km']);
  });
}
