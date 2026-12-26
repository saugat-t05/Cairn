import 'package:cairn/model/level_info.dart';

/// The public profile of a community member, stored at `hikers/{uid}`.
///
/// This is separate from `users/{uid}` on purpose: that document holds the
/// email, phone number and address, which other hikers must not see.
///
/// Firestore fields:
///   name (string), area (string), bio (string), verified (bool),
///   xp (number), totalHikes (number), totalDistanceKm (number),
///   difficulty (string: Easy | Moderate | Hard)
class Hiker {
  const Hiker({
    required this.id,
    required this.name,
    this.area = '',
    this.bio = '',
    this.verified = false,
    this.xp = 0,
    this.totalHikes = 0,
    this.totalDistanceKm = 0,
    this.difficulty = '',
  });

  final String id;
  final String name;
  final String area;
  final String bio;
  final bool verified;
  final int xp;
  final int totalHikes;
  final double totalDistanceKm;
  final String difficulty;

  int get level => LevelInfo.fromXp(xp).level;

  /// "Maya Gurung" -> "MG". Shown in the avatar.
  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory Hiker.fromMap(String id, Map<String, dynamic> map) => Hiker(
    id: id,
    name: map['name'] as String? ?? 'Hiker',
    area: map['area'] as String? ?? '',
    bio: map['bio'] as String? ?? '',
    verified: map['verified'] as bool? ?? false,
    xp: (map['xp'] as num?)?.toInt() ?? 0,
    totalHikes: (map['totalHikes'] as num?)?.toInt() ?? 0,
    totalDistanceKm: (map['totalDistanceKm'] as num?)?.toDouble() ?? 0,
    difficulty: map['difficulty'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'area': area,
    'bio': bio,
    'verified': verified,
    'xp': xp,
    'totalHikes': totalHikes,
    'totalDistanceKm': totalDistanceKm,
    'difficulty': difficulty,
  };
}

/// Test data only, used by the "Add sample hikers" button in debug builds.
/// The ids are fixed so pressing the button twice does not add copies.
const sampleHikers = [
  Hiker(
    id: 'sample-aarav',
    name: 'Aarav Sharma',
    area: 'Kathmandu',
    bio: 'Weekend hiker who likes early starts and ridge walks.',
    verified: true,
    xp: 2650,
    totalHikes: 31,
    totalDistanceKm: 248.5,
    difficulty: 'Hard',
  ),
  Hiker(
    id: 'sample-maya',
    name: 'Maya Gurung',
    area: 'Pokhara',
    bio: 'I hike for the views and the tea stops.',
    verified: true,
    xp: 1700,
    totalHikes: 19,
    totalDistanceKm: 132,
    difficulty: 'Moderate',
  ),
  Hiker(
    id: 'sample-sam',
    name: 'Sam Thapa',
    area: 'Lalitpur',
    bio: 'New to hiking.',
    xp: 600,
    totalHikes: 5,
    totalDistanceKm: 28,
    difficulty: 'Easy',
  ),
];
