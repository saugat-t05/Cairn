import 'package:cairn/model/hike_badge.dart';
import 'package:cairn/model/level_info.dart';
import 'package:cairn/model/record_hike.dart';
import 'package:cairn/services/xp_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Hikes shorter than this are not saved, so tapping Start and Stop at home
/// does not count as a hike.
const double kMinHikeKm = 0.1;

/// What changed when a hike was saved.
class HikeSaveResult {
  const HikeSaveResult({required this.xp, required this.newBadges});

  final XpResult xp;

  /// Badges earned by this hike. Empty most of the time.
  final List<HikeBadge> newBadges;
}

/// Saves finished hikes to `hikes/{hikeId}` and updates `users/{uid}`.
class HikeService {
  HikeService._();

  /// Saves [hike], then adds it to the user's totals, XP and badges.
  ///
  /// Everything happens in one transaction: either all of it is saved or
  /// none of it is. This needs an internet connection.
  static Future<HikeSaveResult> saveHike({
    required String uid,
    required RecordedHike hike,
  }) {
    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);
    final hikeRef = db.collection('hikes').doc();

    return db.runTransaction((tx) async {
      final data = (await tx.get(userRef)).data() ?? <String, dynamic>{};
      final stats = (data['stats'] as Map<String, dynamic>?) ?? const {};

      final totalHikes = ((stats['totalHikes'] as num?)?.toInt() ?? 0) + 1;
      final totalKm =
          ((stats['totalDistanceKm'] as num?)?.toDouble() ?? 0) +
              hike.distanceKm;

      final oldXp = (data['xp'] as num?)?.toInt() ?? 0;
      final earnedXp = xpForHike(distanceKm: hike.distanceKm);

      final newBadges = newlyEarnedBadges(
        totalHikes: totalHikes,
        totalKm: totalKm,
        earnedIds: earnedBadgesFrom(data).keys.toSet(),
      );

      tx.set(hikeRef, {...hike.toMap(), 'userId': uid});
      tx.set(userRef, {
        'stats': {'totalHikes': totalHikes, 'totalDistanceKm': totalKm},
        'xp': oldXp + earnedXp,
        if (newBadges.isNotEmpty)
          'badges': {
            for (final badge in newBadges)
              badge.id: FieldValue.serverTimestamp(),
          },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return HikeSaveResult(
        newBadges: newBadges,
        xp: XpResult(
          xpEarned: earnedXp,
          oldXp: oldXp,
          newXp: oldXp + earnedXp,
        ),
      );
    });
  }
}