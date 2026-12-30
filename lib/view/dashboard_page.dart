import 'package:cairn/view/community_screen.dart';
import 'package:cairn/view/profile_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'edit_profile_screen.dart';
import 'login_page.dart';
import 'package:cairn/model/level_info.dart';
import 'package:cairn/model/quest.dart';
import 'package:cairn/model/trail.dart';
import 'package:cairn/services/badge_notifier.dart';
import 'package:cairn/services/xp_service.dart';
import 'package:cairn/widgets/notification_bell.dart';
import 'package:cairn/widgets/xp_snackbar.dart';
import 'package:cairn/model/user_model.dart';
import 'record_hike_page.dart';
import 'settings.dart';
import 'trails.dart';
import 'package:cairn/theme/app_colors.dart';

/// Main screen after signing in: bottom navigation with five tabs.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _index = 0;
  BadgeNotifier? _badgeNotifier;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) _badgeNotifier = BadgeNotifier(uid: uid)..start();
  }

  @override
  void dispose() {
    _badgeNotifier?.stop();
    super.dispose();
  }

  void _goTo(int index) => setState(() => _index = index);

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(onStartHike: () => _goTo(2), onExplore: () => _goTo(1)),
      const TrailsPage(),
      const RecordHikePage(),
      const CommunityScreen(),
      _ProfileTab(onSignOut: _signOut),
    ];

    return Scaffold(
      backgroundColor: cream,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        backgroundColor: fieldFill,
        indicatorColor: forest.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: forest),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore, color: forest),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.radio_button_checked),
            selectedIcon: Icon(Icons.radio_button_checked, color: flame),
            label: 'Record',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups, color: forest),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: forest),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home tab
// ---------------------------------------------------------------------------

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onStartHike, required this.onExplore});

  final VoidCallback onStartHike;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData && !snapshot.hasError) {
            return const Center(
              child: CircularProgressIndicator(color: forest),
            );
          }

          final data = snapshot.data?.data() ?? const <String, dynamic>{};
          final name =
          ((data['name'] as String?) ?? user.displayName ?? '').trim();
          final firstName =
          name.isEmpty ? 'Hiker' : name.split(RegExp(r'\s+')).first;
          final xp = (data['xp'] as num?)?.toInt() ?? 0;
          final stats = _Stats.fromMap(data);

          return ScrollConfiguration(
            // Lets the mouse drag-scroll on the emulator too.
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
                PointerDeviceKind.stylus,
              },
            ),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _Header(
                  firstName: firstName,
                  xp: xp,
                  streakDays: stats.streakDays,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StatsRow(stats: stats),
                      const SizedBox(height: 16),
                      _StartHikeCard(onTap: onStartHike),
                      if (kDebugMode)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: rust,
                              backgroundColor: rust.withValues(alpha: 0.08),
                              side: const BorderSide(color: rust, width: 1.5),
                              padding:
                              const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.warning_amber_rounded),
                            label: const Text(
                              'DEBUG ONLY: add test hike (+70 XP)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                letterSpacing: 0.4,
                              ),
                            ),
                            onPressed: () async {
                              final r = await XpService.awardForHike(
                                uid: user.uid,
                                distanceKm: 5,
                              );
                              if (context.mounted) showXpResult(context, r);
                            },
                          ),
                        ),
                      const SizedBox(height: 28),
                      _SectionTitle(
                        'Active quests',
                        action: 'See all',
                        onAction: () => _comingSoon(context, 'Quests'),
                      ),
                      const SizedBox(height: 12),
                      _ActiveQuests(uid: user.uid),
                      const SizedBox(height: 18),
                      _SectionTitle(
                        'Popular trails',
                        action: 'Explore',
                        onAction: onExplore,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                _PopularTrails(onExplore: onExplore),
                const SizedBox(height: 28),
              ],
            ),
          );
        },
      ),
    );
  }
}

void _comingSoon(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$feature is coming soon')));
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning,';
  if (hour < 17) return 'Good afternoon,';
  return 'Good evening,';
}

String _formatNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------

/// Reads the `stats` map from the user document. The hike tracker fills
/// these in; until then everything shows 0.
class _Stats {
  const _Stats({
    this.totalHikes = 0,
    this.totalDistanceKm = 0,
    this.totalElevationM = 0,
    this.streakDays = 0,
  });

  final int totalHikes;
  final double totalDistanceKm;
  final int totalElevationM;
  final int streakDays;

  factory _Stats.fromMap(Map<String, dynamic> data) {
    final s = (data['stats'] as Map<String, dynamic>?) ?? const {};
    return _Stats(
      totalHikes: (s['totalHikes'] as num?)?.toInt() ?? 0,
      totalDistanceKm: (s['totalDistanceKm'] as num?)?.toDouble() ?? 0,
      totalElevationM: (s['totalElevationM'] as num?)?.toInt() ?? 0,
      streakDays: (s['streakDays'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Icon for a quest's `icon` field in Firestore.
IconData _questIcon(String name) => switch (name) {
  'walk' => Icons.directions_walk,
  'terrain' => Icons.terrain,
  'sunrise' => Icons.wb_twilight,
  'streak' => Icons.local_fire_department,
  _ => Icons.flag,
};

// ---------------------------------------------------------------------------
// Firestore sections
// ---------------------------------------------------------------------------

/// The signed-in user's unfinished quests, from `users/{uid}/quests`.
class _ActiveQuests extends StatefulWidget {
  const _ActiveQuests({required this.uid});

  final String uid;

  @override
  State<_ActiveQuests> createState() => _ActiveQuestsState();
}

class _ActiveQuestsState extends State<_ActiveQuests> {
  // Created once, so rebuilding the dashboard doesn't reconnect.
  late final Stream<List<Quest>> _quests = Quest.watchActive(widget.uid);
  bool _adding = false;

  Future<void> _addSampleQuests() async {
    setState(() => _adding = true);
    try {
      await Quest.addSampleQuests(widget.uid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add quests: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Quest>>(
      stream: _quests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _EmptyCard(
            icon: Icons.cloud_off,
            text: 'Could not load your quests',
          );
        }
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 80,
            child: Center(child: CircularProgressIndicator(color: forest)),
          );
        }

        final quests = snapshot.data!;
        if (quests.isEmpty) {
          return _EmptyCard(
            icon: Icons.flag_outlined,
            text: 'No active quests yet',
            // Only shown while developing, never in a release build.
            action: kDebugMode
                ? TextButton(
              onPressed: _adding ? null : _addSampleQuests,
              style: TextButton.styleFrom(foregroundColor: forest),
              child: const Text('Add sample quests'),
            )
                : null,
          );
        }

        return Column(
          children: [
            for (final quest in quests.take(3)) _QuestTile(quest: quest),
          ],
        );
      },
    );
  }
}

/// The best-rated trails from the `trails` collection, in a sideways list.
class _PopularTrails extends StatefulWidget {
  const _PopularTrails({required this.onExplore});

  final VoidCallback onExplore;

  @override
  State<_PopularTrails> createState() => _PopularTrailsState();
}

class _PopularTrailsState extends State<_PopularTrails> {
  late final Stream<List<Trail>> _trails = Trail.watchTopRated();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Trail>>(
      stream: _trails,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _EmptyCard(
              icon: Icons.cloud_off,
              text: 'Could not load trails',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator(color: forest)),
          );
        }

        final trails = snapshot.data!;
        if (trails.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _EmptyCard(
              icon: Icons.terrain,
              text: 'No trails yet',
              action: TextButton(
                onPressed: widget.onExplore,
                style: TextButton.styleFrom(foregroundColor: forest),
                child: const Text('Explore'),
              ),
            ),
          );
        }

        return SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: trails.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _TrailCard(
              trail: trails[i],
              onTap: () => openTrailDetail(context, trails[i]),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: forest.withValues(alpha: 0.5)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.black54)),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({
    required this.firstName,
    required this.xp,
    required this.streakDays,
  });

  final String firstName;
  final int xp;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: 250 + top,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _MountainPainter()),
          ),
          Positioned(
            top: top + 16,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StreakChip(days: streakDays),
                    const NotificationBell(),
                  ],
                ),
                const SizedBox(height: 18),
                _LevelCard(xp: xp),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department, color: flame, size: 18),
          const SizedBox(width: 4),
          Text(
            '$days day streak',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    final info = LevelInfo.fromXp(xp);
    final level = info.level;
    final xpInLevel = info.xpIntoLevel;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: forest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: flame,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$level',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Level $level',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                        '$xpInLevel / $kXpPerLevel XP',
                      style:
                      const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: info.progress,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    color: flame,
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

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.hiking,
            value: '${stats.totalHikes}',
            label: 'Hikes',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.route,
            value: '${_formatNumber(stats.totalDistanceKm)} km',
            label: 'Distance',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.terrain,
            value: '${stats.totalElevationM} m',
            label: 'Elevation',
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: forest, size: 22),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ink,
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

class _StartHikeCard extends StatelessWidget {
  const _StartHikeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: forest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: flame,
                child: Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 32),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start a hike',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Record your route, earn XP and check in at waypoints',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        const Spacer(),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: forest),
            child: Text(action!,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}

class _QuestTile extends StatelessWidget {
  const _QuestTile({required this.quest});

  final Quest quest;

  @override
  Widget build(BuildContext context) {
    final fraction = (quest.progress / quest.goal).clamp(0, 1).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: forest.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_questIcon(quest.icon), color: forest),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quest.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: ink,
                        ),
                      ),
                    ),
                    Text(
                      '+${quest.xpReward} XP',
                      style: const TextStyle(
                        color: flame,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  quest.description,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    backgroundColor: fieldBorder,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatNumber(quest.progress)} / ${_formatNumber(quest.goal)}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailCard extends StatelessWidget {
  const _TrailCard({required this.trail, required this.onTap});

  final Trail trail;
  final VoidCallback onTap;

  Color get _difficultyColor => difficultyColor(trail.difficulty);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Material(
        color: fieldFill,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: 84,
                width: double.infinity,
                child: CustomPaint(painter: _MountainPainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _difficultyColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            trail.difficulty,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _difficultyColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.star_rounded,
                            color: flame, size: 18),
                        const SizedBox(width: 2),
                        Text(
                          trail.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.route,
                            size: 15, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          '${_formatNumber(trail.distanceKm)} km',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dawn sky with three mountain ranges, in the Cairn colours.
class _MountainPainter extends CustomPainter {
  const _MountainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [forest, moss, Color(0xFFE9C58F)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    canvas.drawCircle(
      Offset(w * 0.8, h * 0.6),
      24,
      Paint()..color = const Color(0xFFFFE6B8),
    );

    _range(canvas, size, const Color(0xFF8FA796),
        [0.70, 0.55, 0.64, 0.52, 0.62, 0.56, 0.72]);
    _range(canvas, size, moss, [0.82, 0.66, 0.76, 0.62, 0.74, 0.68, 0.80]);
    _range(canvas, size, forest, [0.93, 0.82, 0.88, 0.80, 0.90, 0.84, 0.92]);

    final ground = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.97)
      ..quadraticBezierTo(w * 0.5, h * 0.92, w, h * 0.97)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(ground, Paint()..color = cream);
  }

  void _range(Canvas canvas, Size size, Color color, List<double> peaks) {
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i < peaks.length; i++) {
      path.lineTo(size.width * i / (peaks.length - 1), size.height * peaks[i]);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Placeholder tabs
// ---------------------------------------------------------------------------

class _ComingSoonTab extends StatelessWidget {
  const _ComingSoonTab({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: forest.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            const Text(
              'Coming soon',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'A teammate is building this screen.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const Center(
            child: CircularProgressIndicator(color: forest),
          );
        }

        final data = snapshot.data?.data() ?? const <String, dynamic>{};
        final s = (data['stats'] as Map<String, dynamic>?) ?? const {};

        final user = UserModel(
          id: authUser.uid,
          name: (data['name'] as String?) ?? authUser.displayName ?? '',
          email: (data['email'] as String?) ?? authUser.email ?? '',
          contact: (data['contact'] as String?) ?? '',
          address: data['address'] as String?,
        );

        final stats = ProfileStats(
          streakDays: (s['streakDays'] as num?)?.toInt() ?? 0,
          xp: (data['xp'] as num?)?.toInt() ?? 0,
          hikes: (s['totalHikes'] as num?)?.toInt() ?? 0,
          distanceKm: (s['totalDistanceKm'] as num?)?.toDouble() ?? 0,
        );

        return ProfileScreen(
          user: user,
          stats: stats,
          onEditProfile: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EditProfileScreen(user: user, stats: stats),
            ),
          ),
          onSignOut: onSignOut,
          onSettings: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ),
        );
      },
    );
  }
}