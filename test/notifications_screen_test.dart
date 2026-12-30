import 'dart:async';

import 'package:cairn/model/app_notification.dart';
import 'package:cairn/model/hike_request.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/services/notification_service.dart';
import 'package:cairn/view/notifications_screen.dart';
import 'package:cairn/widgets/notification_bell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A value that can be listened to more than once, like a Firestore stream.
class Live<T> {
  Live(this.value);

  T value;
  final _changes = StreamController<T>.broadcast();

  void set(T next) => _changes.add(value = next);

  Stream<T> watch() => Stream.multi((listener) {
    listener.add(value);
    final sub = _changes.stream.listen(listener.add);
    listener.onCancel = sub.cancel;
  });
}

class FakeNotificationService extends NotificationService {
  FakeNotificationService(List<AppNotification> items) : items = Live(items);

  final Live<List<AppNotification>> items;

  @override
  Stream<List<AppNotification>> watch() => items.watch();

  @override
  Future<void> markRead(Iterable<AppNotification> notifications) async {
    final ids = {for (final n in notifications) n.id};
    items.set([
      for (final n in items.value)
        ids.contains(n.id)
            ? AppNotification.fromMap(n.id, {...n.toMap(), 'read': true})
            : n,
    ]);
  }
}

class FakeCommunityService extends CommunityService {
  FakeCommunityService(HikeRequest request, {this.fail = false})
    : requests = Live({request.id: request});

  final Live<Map<String, HikeRequest>> requests;
  final bool fail;

  @override
  Stream<Map<String, HikeRequest>> watchReceivedRequests() => requests.watch();

  @override
  Future<void> acceptRequest(HikeRequest request) async {
    if (fail) throw Exception('offline');
    requests.set({
      request.id: HikeRequest.fromMap({
        ...request.toMap(),
        'status': 'accepted',
      }),
    });
  }
}

void main() {
  const request = HikeRequest(
    fromUid: 'sita',
    fromName: 'Sita',
    toUid: 'me',
    toName: 'Me',
    message: 'Shivapuri on Saturday?',
  );
  final received = AppNotification.requestReceived(request);
  final badge = AppNotification.badgeEarned(uid: 'me', badgeId: 'first_hike');
  final unreadDot = find.byIcon(Icons.circle);

  Future<void> open(
    WidgetTester tester,
    NotificationService service, {
    bool failAccept = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          service: service,
          community: FakeCommunityService(request, fail: failAccept),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows requests and badges', (tester) async {
    await open(tester, FakeNotificationService([received, badge]));
    expect(find.text('Sita wants to hike with you'), findsOneWidget);
    expect(find.text('Shivapuri on Saturday?'), findsOneWidget);
    expect(find.text('First Steps'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });

  testWidgets('accepting a request marks it accepted and read', (tester) async {
    await open(tester, FakeNotificationService([received]));
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Accepted'), findsOneWidget);
    expect(unreadDot, findsNothing);
  });

  testWidgets('a request can be accepted again after a failure', (
    tester,
  ) async {
    await open(tester, FakeNotificationService([received]), failAccept: true);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not accept'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });

  testWidgets('marks one or all as read', (tester) async {
    await open(tester, FakeNotificationService([received, badge]));
    expect(unreadDot, findsNWidgets(2));
    await tester.tap(find.text('First Steps'));
    await tester.pumpAndSettle();
    expect(unreadDot, findsOneWidget);
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(unreadDot, findsNothing);
    expect(find.text('Mark all as read'), findsNothing);
  });

  testWidgets('says so when there is nothing to show', (tester) async {
    await open(tester, FakeNotificationService([]));
    expect(find.text('No notifications yet.'), findsOneWidget);
  });

  testWidgets('the bell counts unread notifications', (tester) async {
    final service = FakeNotificationService([received, badge]);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: NotificationBell(service: service))),
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await service.markRead([received, badge]);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);
    expect(find.text('2'), findsNothing);
  });

  test('newest notifications come first', () {
    AppNotification at(String id, DateTime? time) => AppNotification(
      id: id,
      toUid: 'me',
      type: NotificationType.badgeEarned,
      title: id,
      createdAt: time,
    );
    final sorted = newestFirst([
      at('old', DateTime(2026, 1, 1)),
      at('saving', null),
      at('new', DateTime(2026, 1, 2)),
    ]);
    expect(sorted.map((n) => n.id), ['saving', 'new', 'old']);
  });

  test('timeAgo', () {
    final now = DateTime(2026, 1, 10, 12);
    String ago(Duration d) => timeAgo(now.subtract(d), now: now);
    expect(timeAgo(null), 'Just now');
    expect(ago(const Duration(seconds: 20)), 'Just now');
    expect(ago(const Duration(minutes: 5)), '5 min ago');
    expect(ago(const Duration(hours: 3)), '3 h ago');
    expect(ago(const Duration(days: 2)), '2 d ago');
    expect(ago(const Duration(days: 9)), '1/1/2026');
  });
}
