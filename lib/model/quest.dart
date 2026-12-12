import 'package:cloud_firestore/cloud_firestore.dart';

/// A quest for one user, stored at `users/{uid}/quests/{questId}`.
///
/// Firestore fields:
///   title (string), description (string), progress (number), goal (number),
///   xpReward (number), icon (string: walk | terrain | sunrise | streak)
class Quest {
  const Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.goal,
    required this.xpReward,
    required this.icon,
  });

  final String id;
  final String title;
  final String description;
  final double progress;
  final double goal;
  final int xpReward;
  final String icon;

  bool get isComplete => progress >= goal;

  static CollectionReference<Map<String, dynamic>> _collectionFor(
      String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('quests');

  factory Quest.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Quest(
      id: doc.id,
      title: (data['title'] as String?) ?? 'Quest',
      description: (data['description'] as String?) ?? '',
      progress: (data['progress'] as num?)?.toDouble() ?? 0,
      goal: (data['goal'] as num?)?.toDouble() ?? 1,
      xpReward: (data['xpReward'] as num?)?.toInt() ?? 0,
      icon: (data['icon'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'progress': progress,
    'goal': goal,
    'xpReward': xpReward,
    'icon': icon,
  };

  /// The user's quests that are not finished yet, updated live.
  static Stream<List<Quest>> watchActive(String uid) =>
      _collectionFor(uid).snapshots().map((snap) => snap.docs
          .map(Quest.fromFirestore)
          .where((quest) => !quest.isComplete)
          .toList());

  /// Gives the user [sampleQuests] so there is something to test with.
  static Future<void> addSampleQuests(String uid) async {
    final batch = FirebaseFirestore.instance.batch();
    final collection = _collectionFor(uid);
    for (final quest in sampleQuests) {
      batch.set(collection.doc(), quest.toMap());
    }
    await batch.commit();
  }
}

/// Test data only, used by the "Add sample quests" button in debug builds.
const sampleQuests = [
  Quest(
    id: '',
    title: 'Weekend Wanderer',
    description: 'Hike 10 km this week',
    progress: 0,
    goal: 10,
    xpReward: 150,
    icon: 'walk',
  ),
  Quest(
    id: '',
    title: 'Summit Seeker',
    description: 'Gain 500 m of elevation',
    progress: 0,
    goal: 500,
    xpReward: 200,
    icon: 'terrain',
  ),
  Quest(
    id: '',
    title: 'Early Bird',
    description: 'Start a hike before 7 AM',
    progress: 0,
    goal: 1,
    xpReward: 100,
    icon: 'sunrise',
  ),
];