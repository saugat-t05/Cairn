/// XP needed to move up one level.
const int kXpPerLevel = 500;

/// Level numbers worked out from a user's total XP.
///
/// Level 1 starts at 0 XP, level 2 at 500 XP, level 3 at 1000 XP, and so on.
/// Home and Profile both use this class so they can never disagree.
class LevelInfo {
  const LevelInfo._(this.xp);

  /// Negative XP is treated as 0.
  factory LevelInfo.fromXp(int xp) => LevelInfo._(xp < 0 ? 0 : xp);

  /// Total XP.
  final int xp;

  int get level => xp ~/ kXpPerLevel + 1;

  /// XP earned since the current level began (0 to 499).
  int get xpIntoLevel => xp % kXpPerLevel;

  /// XP still needed for the next level.
  int get xpToNext => kXpPerLevel - xpIntoLevel;

  /// Progress through the current level, from 0.0 to just under 1.0.
  double get progress => xpIntoLevel / kXpPerLevel;
}

/// XP for one finished hike: 20 for finishing, plus 10 per km,
/// plus 1 for every 20 m climbed. Hikes under 0.1 km give no XP.
int xpForHike({required double distanceKm, int elevationGainM = 0}) {
  if (distanceKm < 0.1) return 0;
  final climb = elevationGainM < 0 ? 0 : elevationGainM;
  return 20 + (distanceKm * 10).round() + (climb / 20).round();
}