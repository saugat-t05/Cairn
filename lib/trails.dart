import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'distance_filter.dart';
import 'model/trail.dart';
import 'record_hike_page.dart';

// Same palette as the Cairn login, profile and dashboard pages.
const _cream = Color(0xFFF8F0E6);
const _forest = Color(0xFF23382F);
const _moss = Color(0xFF4C6B57);
const _ink = Color(0xFF1C2721);
const _fieldFill = Color(0xFFFFFDF7);
const _fieldBorder = Color(0xFFE3D9CB);
const _flame = Color(0xFFE8A33D);
const _rust = Color(0xFFC0533A);

/// Badge colour for a trail difficulty. Also used by the dashboard.
Color difficultyColor(String difficulty) => switch (difficulty) {
  'Easy' => _moss,
  'Hard' => _rust,
  _ => _flame,
};

/// Opens the detail page for [trail].
void openTrailDetail(BuildContext context, Trail trail) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => TrailDetailPage(trail: trail)),
  );
}

String _formatNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

enum TrailSort {
  rating('Top rated'),
  name('Name (A-Z)'),
  shortest('Shortest first'),
  longest('Longest first');

  const TrailSort(this.label);
  final String label;
}

const _difficulties = ['All', 'Easy', 'Moderate', 'Hard'];

// ---------------------------------------------------------------------------
// Trail list (Explore tab)
// ---------------------------------------------------------------------------

/// Explore tab: every trail from Firestore, with search, filter and sort.
class TrailsPage extends StatefulWidget {
  const TrailsPage({super.key});

  @override
  State<TrailsPage> createState() => _TrailsPageState();
}

class _TrailsPageState extends State<TrailsPage> {
  final _searchController = TextEditingController();
  late final Stream<List<Trail>> _trails = Trail.watchAll();

  String _query = '';
  String _difficulty = 'All';
  DistanceFilter _distance = DistanceFilter.any;
  TrailSort _sort = TrailSort.rating;
  bool _addingSamples = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Applies the search text, the difficulty and distance filters and
  /// the sort order.
  List<Trail> _visible(List<Trail> all) {
    final query = _query.trim().toLowerCase();

    final trails = all.where((trail) {
      final matchesName =
          query.isEmpty || trail.name.toLowerCase().contains(query);
      final matchesDifficulty =
          _difficulty == 'All' || trail.difficulty == _difficulty;
      final matchesDistance = _distance.matches(trail.distanceKm);
      return matchesName && matchesDifficulty && matchesDistance;
    }).toList();

    switch (_sort) {
      case TrailSort.rating:
        trails.sort((a, b) => b.rating.compareTo(a.rating));
      case TrailSort.name:
        trails.sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case TrailSort.shortest:
        trails.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case TrailSort.longest:
        trails.sort((a, b) => b.distanceKm.compareTo(a.distanceKm));
    }
    return trails;
  }

  Future<void> _addSampleTrails() async {
    setState(() => _addingSamples = true);
    try {
      await Trail.addSampleTrails();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add trails: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _addingSamples = false);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  /// Resets the search and both filters, keeping the sort order.
  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _difficulty = 'All';
      _distance = DistanceFilter.any;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: const Text('Explore trails',
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: _cream,
        foregroundColor: _ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          PopupMenuButton<TrailSort>(
            tooltip: 'Sort trails',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (_) => [
              for (final sort in TrailSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search by name
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search trails by name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close),
                  onPressed: _clearSearch,
                ),
                filled: true,
                fillColor: _fieldFill,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _fieldBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _forest, width: 1.5),
                ),
              ),
            ),
          ),

          // Filter by difficulty
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final difficulty in _difficulties)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(difficulty),
                      selected: _difficulty == difficulty,
                      onSelected: (_) =>
                          setState(() => _difficulty = difficulty),
                      showCheckmark: false,
                      selectedColor: _forest,
                      backgroundColor: _fieldFill,
                      side: const BorderSide(color: _fieldBorder),
                      labelStyle: TextStyle(
                        color:
                        _difficulty == difficulty ? Colors.white : _ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Filter by distance
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final distance in DistanceFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: distance == DistanceFilter.any
                          ? null
                          : Icon(Icons.route,
                          size: 16,
                          color: _distance == distance
                              ? Colors.white
                              : _forest),
                      label: Text(distance.label),
                      selected: _distance == distance,
                      onSelected: (_) =>
                          setState(() => _distance = distance),
                      showCheckmark: false,
                      selectedColor: _forest,
                      backgroundColor: _fieldFill,
                      side: const BorderSide(color: _fieldBorder),
                      labelStyle: TextStyle(
                        color: _distance == distance ? Colors.white : _ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Trail list
          Expanded(
            child: StreamBuilder<List<Trail>>(
              stream: _trails,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Message(
                    icon: Icons.cloud_off,
                    title: 'Could not load trails',
                    subtitle: '${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: _forest),
                  );
                }

                final all = snapshot.data!;
                if (all.isEmpty) {
                  return _Message(
                    icon: Icons.terrain,
                    title: 'No trails yet',
                    subtitle: 'Trails added to Firestore will show up here.',
                    // Only shown while developing, never in a release build.
                    action: kDebugMode
                        ? FilledButton.icon(
                      onPressed:
                      _addingSamples ? null : _addSampleTrails,
                      style: FilledButton.styleFrom(
                          backgroundColor: _forest),
                      icon: const Icon(Icons.add),
                      label: const Text('Add sample trails'),
                    )
                        : null,
                  );
                }

                final trails = _visible(all);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                      child: Row(
                        children: [
                          Text(
                            '${trails.length} '
                                '${trails.length == 1 ? 'trail' : 'trails'}',
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const Spacer(),
                          Text(
                            _sort.label,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: trails.isEmpty
                          ? _Message(
                        icon: Icons.search_off,
                        title: 'No matching trails',
                        subtitle: 'Try another name, difficulty or distance.',
                        action: OutlinedButton.icon(
                          onPressed: _clearFilters,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _forest,
                            side: const BorderSide(color: _forest),
                          ),
                          icon: const Icon(Icons.filter_alt_off),
                          label: const Text('Clear filters'),
                        ),
                      )
                          : ListView.separated(
                        padding:
                        const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: trails.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                        itemBuilder: (context, i) => _TrailListTile(
                          trail: trails[i],
                          onTap: () =>
                              openTrailDetail(context, trails[i]),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailListTile extends StatelessWidget {
  const _TrailListTile({required this.trail, required this.onTap});

  final Trail trail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(trail.difficulty);

    return Material(
      color: _fieldFill,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _fieldBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _forest.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.terrain, color: _forest, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trail.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: _ink,
                      ),
                    ),
                    if (trail.location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        trail.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _DifficultyBadge(
                            difficulty: trail.difficulty, color: color),
                        const SizedBox(width: 10),
                        const Icon(Icons.route,
                            size: 15, color: Colors.black45),
                        const SizedBox(width: 3),
                        Text(
                          '${_formatNumber(trail.distanceKm)} km',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54),
                        ),
                        const Spacer(),
                        const Icon(Icons.star_rounded,
                            color: _flame, size: 18),
                        const SizedBox(width: 2),
                        Text(
                          trail.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.black38),
            ],
          ),
        ),
      ),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({required this.difficulty, required this.color});

  final String difficulty;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        difficulty,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: _forest.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Trail detail page
// ---------------------------------------------------------------------------

/// Everything about one trail. Opened from the Explore tab and the dashboard.
class TrailDetailPage extends StatelessWidget {
  const TrailDetailPage({super.key, required this.trail});

  final Trail trail;

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(trail.difficulty);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: _cream,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(8, top + 4, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_forest, _moss],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButton(color: Colors.white),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.terrain,
                          color: Colors.white70, size: 40),
                      const SizedBox(height: 10),
                      Text(
                        trail.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (trail.location.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: Colors.white70, size: 16),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                trail.location,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Difficulty and rating
                Row(
                  children: [
                    _DifficultyBadge(
                        difficulty: trail.difficulty, color: color),
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: _flame, size: 22),
                    const SizedBox(width: 4),
                    Text(
                      trail.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const Text(' / 5',
                        style: TextStyle(color: Colors.black54)),
                  ],
                ),
                const SizedBox(height: 16),

                // Distance, elevation, time
                Row(
                  children: [
                    Expanded(
                      child: _InfoCard(
                        icon: Icons.route,
                        value: '${_formatNumber(trail.distanceKm)} km',
                        label: 'Distance',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoCard(
                        icon: Icons.trending_up,
                        value: '${trail.elevationGainM} m',
                        label: 'Elevation',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoCard(
                        icon: Icons.schedule,
                        value: trail.durationHours > 0
                            ? '${_formatNumber(trail.durationHours)} h'
                            : '-',
                        label: 'Time',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // About
                const Text(
                  'About this trail',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  trail.description.isEmpty
                      ? 'No description yet.'
                      : trail.description,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 28),

                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecordHikePage(trail: trail),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'Start this hike',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _fieldBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: _forest, size: 22),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}