import 'package:cairn/model/level_info.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// What happened when XP was awarded. Use it to show a message.
class XpResult {
  const XpResult({
    required this.xpEarned,
    required this.oldXp,
    required this.newXp,
  });

  final int xpEarned;
  final int oldXp;
  final int newXp;

  int get oldLevel => LevelInfo.fromXp(oldXp).level;
  int get newLevel => LevelInfo.fromXp(newXp).level;
  bool get leveledUp => newLevel > oldLevel;
}

/// Adds XP to `users/{uid}.xp`.
///
/// Home and Profile both stream that document, so they update by themselves
/// as soon as the write finishes.
class XpService {
  XpService._();

  /// Call this right after a hike has been saved.
  static Future<XpResult> awardForHike({
    required String uid,
    required double distanceKm,
    int elevationGainM = 0,
  }) {
    return awardXp(
      uid: uid,
      amount: xpForHike(distanceKm: distanceKm, elevationGainM: elevationGainM),
    );
  }

  /// Adds [amount] XP (for example a quest reward). Does nothing if it is 0
  /// or less.
  static Future<XpResult> awardXp({
    required String uid,
    required int amount,
  }) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);

    if (amount <= 0) {
      final snap = await ref.get();
      final xp = (snap.data()?['xp'] as num?)?.toInt() ?? 0;
      return XpResult(xpEarned: 0, oldXp: xp, newXp: xp);
    }

    // A transaction, so the old and new XP we report match what was stored.
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final oldXp = (snap.data()?['xp'] as num?)?.toInt() ?? 0;
      final newXp = oldXp + amount;
      tx.set(
        ref,
        {'xp': newXp, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
      return XpResult(xpEarned: amount, oldXp: oldXp, newXp: newXp);
    });
  }
}