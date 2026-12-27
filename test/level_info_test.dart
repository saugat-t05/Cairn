import 'package:cairn/model/level_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LevelInfo', () {
    test('0 XP is level 1 with an empty bar', () {
      final info = LevelInfo.fromXp(0);
      expect(info.level, 1);
      expect(info.xpIntoLevel, 0);
      expect(info.progress, 0);
    });

    test('499 XP is still level 1, 500 XP is level 2', () {
      expect(LevelInfo.fromXp(499).level, 1);
      expect(LevelInfo.fromXp(500).level, 2);
      expect(LevelInfo.fromXp(500).xpIntoLevel, 0);
    });

    test('1250 XP is level 3, halfway through', () {
      final info = LevelInfo.fromXp(1250);
      expect(info.level, 3);
      expect(info.xpIntoLevel, 250);
      expect(info.xpToNext, 250);
      expect(info.progress, 0.5);
    });

    test('negative XP is treated as 0', () {
      expect(LevelInfo.fromXp(-40).level, 1);
      expect(LevelInfo.fromXp(-40).xp, 0);
    });
  });

  group('xpForHike', () {
    test('tiny or empty hikes give no XP', () {
      expect(xpForHike(distanceKm: 0), 0);
      expect(xpForHike(distanceKm: 0.05), 0);
    });

    test('5 km gives 20 + 50 = 70 XP', () {
      expect(xpForHike(distanceKm: 5), 70);
    });

    test('elevation adds 1 XP per 20 m', () {
      expect(xpForHike(distanceKm: 10, elevationGainM: 1000), 170);
    });

    test('negative elevation is ignored', () {
      expect(xpForHike(distanceKm: 5, elevationGainM: -200), 70);
    });
  });
}