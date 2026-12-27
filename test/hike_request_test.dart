import 'package:cairn/model/hike_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const request = HikeRequest(
    fromUid: 'me',
    fromName: 'Me',
    toUid: 'maya',
    toName: 'Maya',
    message: 'Shivapuri on Saturday?',
  );

  test('a new request is pending and has one id per pair of hikers', () {
    expect(request.status, 'pending');
    expect(request.id, 'me_maya');
  });

  test('toMap and fromMap keep every field', () {
    expect(HikeRequest.fromMap(request.toMap()).toMap(), request.toMap());
  });
}
