/// Distance filter options for the trail list.
enum DistanceFilter {
  any('Any distance'),
  short('Under 8 km'),
  medium('8-12 km'),
  long('Over 12 km');

  const DistanceFilter(this.label);
  final String label;

  bool matches(double km) => switch (this) {
    DistanceFilter.any => true,
    DistanceFilter.short => km < 8,
    DistanceFilter.medium => km >= 8 && km <= 12,
    DistanceFilter.long => km > 12,
  };
}