import 'dart:async';

import 'package:cairn/model/hiker.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/view/community_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for Firestore and remembers what was sent.
class FakeCommunityService extends CommunityService {
  FakeCommunityService({this.hikers = const [], this.failSends = false});

  final List<Hiker> hikers;
  final bool failSends;
  final sent = <String, String>{};
  final _changes = StreamController<Set<String>>.broadcast();

  @override
  Stream<List<Hiker>> watchVerifiedHikers() => Stream.value(hikers);

  @override
  Stream<Set<String>> watchRequestedIds() => Stream.multi((listener) {
    listener.add(sent.keys.toSet());
    final sub = _changes.stream.listen(listener.add);
    listener.onCancel = sub.cancel;
  });

  @override
  Future<void> sendRequest(Hiker hiker, {String message = ''}) async {
    if (failSends) throw Exception('offline');
    sent[hiker.id] = message;
    _changes.add(sent.keys.toSet());
  }
}

void main() {
  final hikers = sampleHikers.where((h) => h.verified).toList();

  Future<void> open(WidgetTester tester, CommunityService service) async {
    await tester.pumpWidget(
      MaterialApp(home: CommunityScreen(service: service)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openRequestSheet(WidgetTester tester) async {
    await tester.tap(find.text('Maya Gurung'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Request to hike together'));
    await tester.tap(find.text('Request to hike together'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens a verified hiker and sends one request', (tester) async {
    final service = FakeCommunityService(hikers: hikers);
    await open(tester, service);
    expect(find.text('Level 4 · Pokhara'), findsOneWidget);

    await openRequestSheet(tester);
    expect(find.text('Verified hiker'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Shivapuri on Saturday?');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(service.sent, {'sample-maya': 'Shivapuri on Saturday?'});
    expect(find.text('Request sent to Maya Gurung'), findsOneWidget);

    // The button is now off, so a second request cannot be sent.
    await tester.tap(find.text('Request sent'));
    await tester.pumpAndSettle();
    expect(find.text('Send request'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Requested'), findsOneWidget);
  });

  testWidgets('keeps the message when sending fails', (tester) async {
    await open(tester, FakeCommunityService(hikers: hikers, failSends: true));
    await openRequestSheet(tester);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not send'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Send request'), findsOneWidget);
  });

  testWidgets('says so when there are no verified hikers', (tester) async {
    await open(tester, FakeCommunityService());
    expect(find.text('No verified hikers yet.'), findsOneWidget);
  });
}
