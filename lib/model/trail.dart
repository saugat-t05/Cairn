import 'package:cloud_firestore/cloud_firestore.dart';

/// A hiking trail stored in the Firestore `trails` collection.
///
/// Firestore fields:
///   name (string), location (string), difficulty (string: Easy | Moderate | Hard),
///   distanceKm (number), elevationGainM (number), durationHours (number),
///   rating (number, 0-5), description (string),
///   startLat, startLng (numbers, optional: where the trail starts)
class Trail {
  const Trail({
    required this.id,
    required this.name,
    required this.location,
    required this.difficulty,
    required this.distanceKm,
    required this.elevationGainM,
    required this.durationHours,
    required this.rating,
    required this.description,
    this.startLat,
    this.startLng,
  });

  final String id;
  final String name;
  final String location;
  final String difficulty; // Easy | Moderate | Hard
  final double distanceKm;
  final int elevationGainM;
  final double durationHours;
  final double rating;
  final String description;

  /// Where the trail starts. Null for trails added before this was stored.
  final double? startLat;
  final double? startLng;

  bool get hasStart => startLat != null && startLng != null;

  static CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('trails');

  factory Trail.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Trail(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Unnamed trail',
      location: (data['location'] as String?) ?? '',
      difficulty: (data['difficulty'] as String?) ?? 'Moderate',
      distanceKm: (data['distanceKm'] as num?)?.toDouble() ?? 0,
      elevationGainM: (data['elevationGainM'] as num?)?.toInt() ?? 0,
      durationHours: (data['durationHours'] as num?)?.toDouble() ?? 0,
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      description: (data['description'] as String?) ?? '',
      startLat: (data['startLat'] as num?)?.toDouble(),
      startLng: (data['startLng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'location': location,
    'difficulty': difficulty,
    'distanceKm': distanceKm,
    'elevationGainM': elevationGainM,
    'durationHours': durationHours,
    'rating': rating,
    'description': description,
    if (startLat != null) 'startLat': startLat,
    if (startLng != null) 'startLng': startLng,
  };

  /// Every trail, updated live.
  static Stream<List<Trail>> watchAll() => _collection
      .snapshots()
      .map((snap) => snap.docs.map(Trail.fromFirestore).toList());

  /// The best-rated trails, for the dashboard.
  static Stream<List<Trail>> watchTopRated({int limit = 5}) => _collection
      .orderBy('rating', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs.map(Trail.fromFirestore).toList());

  /// Writes [sampleTrails] to Firestore so there is something to test with.
  static Future<void> addSampleTrails() async {
    final batch = FirebaseFirestore.instance.batch();
    for (final trail in sampleTrails) {
      batch.set(_collection.doc(), trail.toMap());
    }
    await batch.commit();
  }
}

/// Test data only, used by the "Add sample trails" button in debug builds.
const sampleTrails = [
  Trail(
    id: '',
    name: 'Shivapuri Peak',
    location: 'Shivapuri Nagarjun National Park',
    difficulty: 'Moderate',
    distanceKm: 12,
    elevationGainM: 1050,
    durationHours: 6,
    rating: 4.6,
    description:
    'A forest climb from Budhanilkantha to the top of Shivapuri, '
        'passing Nagi Gumba. Clear days give views of the Himalaya.',
    startLat: 27.7795,
    startLng: 85.3622,
  ),
  Trail(
    id: '',
    name: 'Champadevi Hill',
    location: 'Pharping, Kathmandu',
    difficulty: 'Moderate',
    distanceKm: 9.5,
    elevationGainM: 850,
    durationHours: 5,
    rating: 4.5,
    description:
    'A ridge walk through pine forest to the Champadevi shrine, '
        'with wide views over the Kathmandu valley.',
    startLat: 27.6129,
    startLng: 85.2628,
  ),
  Trail(
    id: '',
    name: 'Nagarkot Sunrise Trail',
    location: 'Nagarkot, Bhaktapur',
    difficulty: 'Easy',
    distanceKm: 6,
    elevationGainM: 300,
    durationHours: 2.5,
    rating: 4.7,
    description:
    'A gentle walk to the view tower. Start early to watch the sun '
        'rise over the mountains.',
    startLat: 27.7151,
    startLng: 85.5206,
  ),
  Trail(
    id: '',
    name: 'Chandragiri Ridge',
    location: 'Thankot, Kathmandu',
    difficulty: 'Hard',
    distanceKm: 14,
    elevationGainM: 1100,
    durationHours: 7,
    rating: 4.4,
    description:
    'A long, steep climb to the Chandragiri hilltop and the '
        'Bhaleshwor Mahadev temple.',
    startLat: 27.6886,
    startLng: 85.2077,
  ),
  Trail(
    id: '',
    name: 'Phulchowki Summit',
    location: 'Godawari, Lalitpur',
    difficulty: 'Hard',
    distanceKm: 16,
    elevationGainM: 1300,
    durationHours: 8,
    rating: 4.3,
    description:
    'The highest hill around the valley, through rhododendron forest '
        'that is full of birds and flowers in spring.',
    startLat: 27.5959,
    startLng: 85.3889,
  ),
  Trail(
    id: '',
    name: 'Jamacho Gumba',
    location: 'Nagarjun Forest, Kathmandu',
    difficulty: 'Easy',
    distanceKm: 7.5,
    elevationGainM: 600,
    durationHours: 3.5,
    rating: 4.2,
    description:
    'A shaded forest path to the Jamacho stupa and view tower on '
        'top of Nagarjun hill.',
    startLat: 27.7365,
    startLng: 85.2918,
  ),
];