import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cairn/theme/app_colors.dart';

import 'reset_password_sheet.dart';
import 'safety_screen.dart';

// Firestore: one document per user at settings/{uid}
//   units:         'km' | 'mi'
//   profilePublic: true | false
//   notifications: { inApp, hikeReminders, questUpdates, social }
//   updatedAt:     server timestamp

enum DistanceUnit { km, mi }

class AppSettings {
  const AppSettings({
    this.units = DistanceUnit.km,
    this.profilePublic = true,
    this.inApp = true,
    this.hikeReminders = true,
    this.questUpdates = true,
    this.social = true,
  });

  final DistanceUnit units;
  final bool profilePublic;

  /// The notifications list: hike requests and badges earned.
  final bool inApp;
  final bool hikeReminders;
  final bool questUpdates;
  final bool social;

  factory AppSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const AppSettings();
    final n = (map['notifications'] as Map<String, dynamic>?) ?? const {};
    return AppSettings(
      units: map['units'] == 'mi' ? DistanceUnit.mi : DistanceUnit.km,
      profilePublic: map['profilePublic'] as bool? ?? true,
      inApp: n['inApp'] as bool? ?? true,
      hikeReminders: n['hikeReminders'] as bool? ?? true,
      questUpdates: n['questUpdates'] as bool? ?? true,
      social: n['social'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'units': units.name,
    'profilePublic': profilePublic,
    'notifications': {
      'inApp': inApp,
      'hikeReminders': hikeReminders,
      'questUpdates': questUpdates,
      'social': social,
    },
  };

  AppSettings copyWith({
    DistanceUnit? units,
    bool? profilePublic,
    bool? inApp,
    bool? hikeReminders,
    bool? questUpdates,
    bool? social,
  }) =>
      AppSettings(
        units: units ?? this.units,
        profilePublic: profilePublic ?? this.profilePublic,
        inApp: inApp ?? this.inApp,
        hikeReminders: hikeReminders ?? this.hikeReminders,
        questUpdates: questUpdates ?? this.questUpdates,
        social: social ?? this.social,
      );

  /// Teammates can use this: settings.formatDistance(5.2) -> "5.2 km" / "3.2 mi"
  String formatDistance(double km, {int decimals = 1}) =>
      units == DistanceUnit.mi
          ? '${(km * 0.621371).toStringAsFixed(decimals)} mi'
          : '${km.toStringAsFixed(decimals)} km';
}

/// Loads and saves the signed-in user's settings in Firestore.
class SettingsService {
  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection('settings').doc(uid);

  static String get _uid => FirebaseAuth.instance.currentUser!.uid;

  static Stream<AppSettings> watch() =>
      _doc(_uid).snapshots().map((s) => AppSettings.fromMap(s.data()));

  static Future<AppSettings> load() async =>
      AppSettings.fromMap((await _doc(_uid).get()).data());

  /// Another user's settings, to check if they want to be notified.
  static Future<AppSettings> loadFor(String uid) async =>
      AppSettings.fromMap((await _doc(uid).get()).data());

  static Future<void> save(AppSettings settings) =>
      _doc(_uid).set({
        ...settings.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  AppSettings? _settings;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final s = await SettingsService.load();
      if (mounted) setState(() => _settings = s);
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Could not load your settings.');
      }
    }
  }

  /// Shows the change at once, then saves. Undoes it if saving fails.
  Future<void> _update(AppSettings next) async {
    final previous = _settings;
    setState(() => _settings = next);
    try {
      await SettingsService.save(next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _settings = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Check your connection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Settings',
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_loadError!, style: const TextStyle(color: Colors.black54)),
            TextButton(
              onPressed: _load,
              style: TextButton.styleFrom(foregroundColor: forest),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    final s = _settings;
    if (s == null) {
      return const Center(child: CircularProgressIndicator(color: forest));
    }

    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const _SectionTitle('Units'),
        _Card(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.straighten, color: forest),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text('Distance',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: ink)),
                ),
                SegmentedButton<DistanceUnit>(
                  segments: const [
                    ButtonSegment(value: DistanceUnit.km, label: Text('km')),
                    ButtonSegment(value: DistanceUnit.mi, label: Text('mi')),
                  ],
                  selected: {s.units},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) =>
                      _update(s.copyWith(units: v.first)),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: forest,
                    selectedForegroundColor: Colors.white,
                    foregroundColor: forest,
                  ),
                ),
              ],
            ),
          ),
        ]),
        const _SectionTitle('Privacy'),
        _Card(children: [
          _SwitchRow(
            icon: s.profilePublic ? Icons.public : Icons.lock_outline,
            title: 'Public profile',
            subtitle: s.profilePublic
                ? 'Other hikers can find you and see your profile'
                : 'Only you can see your profile',
            value: s.profilePublic,
            onChanged: (v) => _update(s.copyWith(profilePublic: v)),
          ),
        ]),
        const _SectionTitle('Notifications'),
        _Card(children: [
          _SwitchRow(
            icon: Icons.notifications_outlined,
            title: 'In-app notifications',
            subtitle: 'Hike requests and badges you earn',
            value: s.inApp,
            onChanged: (v) => _update(s.copyWith(inApp: v)),
          ),
          const Divider(height: 1, color: fieldBorder),
          _SwitchRow(
            icon: Icons.alarm,
            title: 'Hike reminders',
            subtitle: 'Reminders to keep your streak going',
            value: s.hikeReminders,
            onChanged: (v) => _update(s.copyWith(hikeReminders: v)),
          ),
          const Divider(height: 1, color: fieldBorder),
          _SwitchRow(
            icon: Icons.emoji_events_outlined,
            title: 'Quest updates',
            subtitle: 'New quests and completed goals',
            value: s.questUpdates,
            onChanged: (v) => _update(s.copyWith(questUpdates: v)),
          ),
          const Divider(height: 1, color: fieldBorder),
          _SwitchRow(
            icon: Icons.group_outlined,
            title: 'Social activity',
            subtitle: 'New followers and friends\' hikes',
            value: s.social,
            onChanged: (v) => _update(s.copyWith(social: v)),
          ),
        ]),
        const _SectionTitle('Safety'),
        _Card(children: [
          ListTile(
            leading: const Icon(Icons.health_and_safety_outlined,
                color: forest),
            title: const Text('Safety and SOS',
                style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
            subtitle: const Text('Emergency contacts and SOS button'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SafetyScreen()),
            ),
          ),
        ]),
        const _SectionTitle('Account'),
        _Card(children: [
          ListTile(
            leading: const Icon(Icons.lock_reset, color: forest),
            title: const Text('Change password',
                style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
            subtitle: Text('Send a reset link to $email'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showResetPasswordSheet(context, initialEmail: email),
          ),
        ]),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Colors.black54,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(children: children),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: forest),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.white,
      activeTrackColor: forest,
    );
  }
}