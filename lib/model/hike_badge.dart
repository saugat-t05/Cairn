import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// One badge, and what a hiker must do to earn it.
class HikeBadge {
  const HikeBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.requiredHikes = 0,
    this.requiredKm = 0,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int requiredHikes;
  final double requiredKm;

  /// Has the hiker done enough to earn this badge?
  bool isReached({required int totalHikes, required double totalKm}) =>
      totalHikes >= requiredHikes && totalKm >= requiredKm;

  /// How close the hiker is, from 0.0 to 1.0.
  double progress({required int totalHikes, required double totalKm}) {
    final value = requiredKm > 0
        ? totalKm / requiredKm
        : totalHikes / requiredHikes;
    return value.clamp(0.0, 1.0).toDouble();
  }

  /// For example "4.5 / 10 km".
  String progressLabel({required int totalHikes, required double totalKm}) =>
      requiredKm > 0
          ? '${totalKm.toStringAsFixed(1)} / ${requiredKm.toStringAsFixed(0)} km'
          : '$totalHikes / $requiredHikes hike';
}

/// Every badge in the app.
const hikeBadges = [
  HikeBadge(
    id: 'first_hike',
    name: 'First Steps',
    description: 'Finish your first hike',
    icon: Icons.hiking,
    requiredHikes: 1,
  ),
  HikeBadge(
    id: 'distance_10km',
    name: '10 km Explorer',
    description: 'Hike 10 km in total',
    icon: Icons.terrain,
    requiredKm: 10,
  ),
  HikeBadge(
    id: 'distance_100km',
    name: '100 km Legend',
    description: 'Hike 100 km in total',
    icon: Icons.emoji_events,
    requiredKm: 100,
  ),
];

/// Badges the hiker has just reached and does not have yet.
List<HikeBadge> newlyEarnedBadges({
  required int totalHikes,
  required double totalKm,
  required Set<String> earnedIds,
}) => [
  for (final badge in hikeBadges)
    if (!earnedIds.contains(badge.id) &&
        badge.isReached(totalHikes: totalHikes, totalKm: totalKm))
      badge,
];

/// Reads the user's earned badges from Firestore data.
Map<String, DateTime?> earnedBadgesFrom(Map<String, dynamic> userData) {
  final raw = userData['badges'];
  if (raw is! Map) return {};
  return {
    for (final entry in raw.entries)
      entry.key.toString(): entry.value is Timestamp
          ? (entry.value as Timestamp).toDate()
          : null,
  };
}