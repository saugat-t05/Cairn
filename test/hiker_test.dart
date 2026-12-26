import 'package:cairn/model/hiker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing fields get safe defaults and count as not verified', () {
    final hiker = Hiker.fromMap('a', const {});
    expect(hiker.name, 'Hiker');
    expect(hiker.verified, isFalse);
    expect(hiker.level, 1);
  });

  test('toMap and fromMap keep every field', () {
    final maya = sampleHikers[1];
    final copy = Hiker.fromMap(maya.id, maya.toMap());
    expect(copy.id, maya.id);
    expect(copy.toMap(), maya.toMap());
  });

  test('level comes from XP', () {
    expect(const Hiker(id: 'a', name: 'A', xp: 1700).level, 4);
  });

  test('initials handle one, many and no names', () {
    expect(const Hiker(id: 'a', name: 'Maya').initials, 'M');
    expect(const Hiker(id: 'a', name: 'Maya  Devi Gurung').initials, 'MG');
    expect(const Hiker(id: 'a', name: '  ').initials, '?');
  });
}
