import 'package:cairn/model/hike_badge.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns the ids of the badges earned with these totals.
List<String> earn(int hikes, double km, [Set<String> have = const {}]) =>
    newlyEarnedBadges(
      totalHikes: hikes,
      totalKm: km,
      earnedIds: have,
    ).map((b) => b.id).toList();

void main() {
  test('no hikes earns nothing', () {
    expect(earn(0, 0), isEmpty);
  });

  test('the first hike earns the first badge', () {
    expect(earn(1, 3), ['first_hike']);
  });

  test('10 km is earned at 10, not at 9.9', () {
    expect(earn(2, 9.9, {'first_hike'}), isEmpty);
    expect(earn(2, 10, {'first_hike'}), ['distance_10km']);
  });

  test('100 km is earned at 100', () {
    expect(earn(20, 100, {'first_hike', 'distance_10km'}), ['distance_100km']);
  });

  test('a badge is never earned twice', () {
    expect(earn(5, 50, {'first_hike', 'distance_10km'}), isEmpty);
  });
}