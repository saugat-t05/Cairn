import 'package:flutter/material.dart';
import 'package:cairn/model/level_info.dart';
import 'package:cairn/model/user_model.dart';
import 'package:cairn/theme/app_colors.dart';

/// Gamification numbers. These are placeholders for now; later you can load
/// them from Firestore (e.g. add fields to UserModel or a separate stats doc).
class ProfileStats {
  final int streakDays;
  final int xp;
  final int hikes;
  final double distanceKm;

  const ProfileStats({
    this.streakDays = 7,
    this.xp = 1250,
    this.hikes = 12,
    this.distanceKm = 86.4,
  });

  static const int xpPerLevel = kXpPerLevel;

  LevelInfo get _info => LevelInfo.fromXp(xp);
  int get level => _info.level;
  int get xpIntoLevel => _info.xpIntoLevel;
  double get levelProgress => _info.progress;
}

class ProfileScreen extends StatelessWidget {
  final UserModel user;
  final ProfileStats stats;
  final VoidCallback? onEditProfile;
  final VoidCallback? onSignOut;
  final VoidCallback? onSettings;

  const ProfileScreen({
    super.key,
    required this.user,
    this.stats = const ProfileStats(),
    this.onEditProfile,
    this.onSignOut,
    this.onSettings,
  });

  String get _initials {
    final parts = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: ink,
        centerTitle: true,
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (onSettings != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: onSettings,
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildLevelCard(),
                  const SizedBox(height: 16),
                  _buildStatsRow(),
                  const SizedBox(height: 24),
                  _buildInfoCard(),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: onEditProfile ?? () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: forest,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Edit Profile'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onSignOut ?? () {},
                    style: TextButton.styleFrom(foregroundColor: forest),
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: forest,
          child: Text(
            _initials,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: cream,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          user.email,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildLevelCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: forest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Level ${stats.level}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: cream,
                ),
              ),
              Text(
                '${stats.xp} XP',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: flame,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: stats.levelProgress,
              minHeight: 10,
              backgroundColor: const Color(0x33FFFFFF),
              valueColor: const AlwaysStoppedAnimation<Color>(flame),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${stats.xpIntoLevel} / ${ProfileStats.xpPerLevel} XP to next level',
            style: const TextStyle(fontSize: 12, color: Color(0xB3FFFFFF)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.local_fire_department,
            iconColor: flame,
            value: '${stats.streakDays}',
            label: 'Day streak',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.terrain,
            iconColor: forest,
            value: '${stats.hikes}',
            label: 'Hikes',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.route,
            iconColor: forest,
            value: stats.distanceKm.toStringAsFixed(1),
            label: 'km hiked',
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    final address = (user.address == null || user.address!.trim().isEmpty)
        ? 'Not added'
        : user.address!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        children: [
          _InfoRow(icon: Icons.person_outline, label: 'Name', value: user.name),
          const Divider(height: 1, color: fieldBorder),
          _InfoRow(icon: Icons.email_outlined, label: 'Email', value: user.email),
          const Divider(height: 1, color: fieldBorder),
          _InfoRow(icon: Icons.phone_outlined, label: 'Contact', value: user.contact),
          const Divider(height: 1, color: fieldBorder),
          _InfoRow(icon: Icons.location_on_outlined, label: 'Address', value: address),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: forest, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ink,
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