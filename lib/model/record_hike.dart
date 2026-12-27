import 'package:latlong2/latlong.dart';

/// A finished hike, built by the Record screen when the user taps Finish.
///
/// The Record screen only creates this object. Saving it to Firestore and
/// showing it in hike history is done by the hike history code.
class RecordedHike {
  const RecordedHike({
    required this.distanceKm,
    required this.duration,
    required this.finishedAt,
    required this.route,
    this.trailId,
    this.trailName,
  });

  /// Distance walked, in kilometres.
  final double distanceKm;

  /// Time on the trail (paused time is not counted).
  final Duration duration;

  final DateTime finishedAt;

  /// GPS points of the walk. Each pause starts a new segment, so a pause
  /// never draws a straight line across the map.
  final List<List<LatLng>> route;

  /// Set when the hike was started from a trail's detail page.
  final String? trailId;
  final String? trailName;

  /// Ready to write to Firestore. Firestore does not allow arrays inside
  /// arrays, so the route is flattened into one list of points.
  Map<String, dynamic> toMap() => {
    'distanceKm': distanceKm,
    'durationSeconds': duration.inSeconds,
    'finishedAt': finishedAt, // Firestore stores a DateTime as a Timestamp
    'trailId': trailId,
    'trailName': trailName,
    'route': [
      for (final segment in route)
        for (final p in segment) {'lat': p.latitude, 'lng': p.longitude},
    ],
  };
}