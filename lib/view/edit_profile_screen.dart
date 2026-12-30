import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cairn/model/user_model.dart';
import 'profile_screen.dart' show ProfileStats;
import 'reset_password_sheet.dart' show showResetPasswordSheet;
import 'settings.dart' show AppSettings, SettingsPage, SettingsService;
import 'package:cairn/theme/app_colors.dart';

const _activities = ['Trekking', 'Hiking', 'Trail Running', 'Camping'];
const _difficulties = ['Any', 'Easy', 'Moderate', 'Hard'];

const _chip = Color(0xFFE4E8E0);
const _muted = Colors.black54;

/// What the screen hands back when the user taps "Save Changes".
/// UserModel has no username/bio/preferences yet, so they travel here;
/// map them onto Firestore however you store them.
class EditProfileResult {
  final String username;
  final String displayName;
  final String bio;
  final String preferredActivity;
  final String preferredDifficulty;

  const EditProfileResult({
    required this.username,
    required this.displayName,
    required this.bio,
    required this.preferredActivity,
    required this.preferredDifficulty,
  });
}

class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  final ProfileStats stats;

  /// Optional starting values (defaults derived from [user] where possible).
  final String? initialUsername;
  final String initialBio;
  final String initialActivity;
  final String initialDifficulty;

  /// Profile photo. Falls back to initials when null.
  final ImageProvider? avatar;

  final VoidCallback? onChangePhoto;
  final VoidCallback? onChangeEmail;
  final VoidCallback? onChangePassword;

  /// Called after the Firestore write succeeds; the screen then pops with the result.
  final ValueChanged<EditProfileResult>? onSave;

  /// UI preview with fake data: skips all Firebase reads and writes.
  final bool preview;

  const EditProfileScreen({
    super.key,
    required this.user,
    this.stats = const ProfileStats(),
    this.initialUsername,
    this.initialBio = '',
    this.initialActivity = 'Trekking',
    this.initialDifficulty = 'Any',
    this.avatar,
    this.onChangePhoto,
    this.onChangeEmail,
    this.onChangePassword,
    this.onSave,
    this.preview = false,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late String _username = widget.initialUsername ??
      widget.user.name.replaceAll(RegExp(r'\s+'), '');
  late String _displayName = widget.user.name;
  late String _bio = widget.initialBio;
  late String _activity = widget.initialActivity;
  late String _difficulty = widget.initialDifficulty;
  bool _saving = false;

  DocumentReference<Map<String, dynamic>> get _userDoc => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  @override
  void initState() {
    super.initState();
    _loadFromFirestore();
  }

  Future<void> _loadFromFirestore() async {
    if (widget.preview) return;
    try {
      final data = (await _userDoc.get()).data();
      if (data == null || !mounted) return;
      final prefs = (data['preferences'] as Map<String, dynamic>?) ?? {};
      setState(() {
        _username = data['username'] as String? ?? _username;
        _displayName = data['name'] as String? ?? _displayName;
        _bio = data['bio'] as String? ?? _bio;
        _activity = prefs['activity'] as String? ?? _activity;
        _difficulty = prefs['difficulty'] as String? ?? _difficulty;
      });
    } on FirebaseException {
      // Keep the defaults if the read fails.
    }
  }

  String get _initials {
    final parts = _displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  // ---------- actions ----------

  Future<void> _editText({
    required String title,
    required String initial,
    required ValueChanged<String> onDone,
    int maxLength = 30,
    int maxLines = 1,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextEditDialog(
        title: title,
        initial: initial,
        maxLength: maxLength,
        maxLines: maxLines,
      ),
    );
    if (result != null && result.isNotEmpty && mounted) {
      setState(() => onDone(result));
    }
  }

  Future<void> _pickOption({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onPicked,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: fieldFill,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
            for (final option in options)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(option, style: const TextStyle(color: ink)),
                trailing: option == current
                    ? const Icon(Icons.check, color: forest)
                    : null,
                onTap: () => Navigator.pop(ctx, option),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => onPicked(picked));
  }

  Future<void> _changePassword() =>
      showResetPasswordSheet(context, initialEmail: widget.user.email);

  Future<void> _changeEmail() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newEmail = await showDialog<String>(
      context: context,
      builder: (_) => _TextEditDialog(
        title: 'New email address',
        initial: user.email ?? '',
        maxLength: 80,
        maxLines: 1,
      ),
    );
    if (newEmail == null || newEmail.isEmpty || newEmail == user.email) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    if (!newEmail.contains('@') || !newEmail.contains('.')) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter a valid email address.')),
      );
      return;
    }

    try {
      await user.verifyBeforeUpdateEmail(newEmail);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'We sent a link to $newEmail. Open it to finish changing your email.',
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'requires-recent-login' =>
        'For security, sign out and sign in again, then try again.',
        'email-already-in-use' => 'That email is already used by another account.',
        'invalid-email' => 'That email address is not valid.',
        _ => 'Could not change email. Please try again.',
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    final result = EditProfileResult(
      username: _username,
      displayName: _displayName,
      bio: _bio,
      preferredActivity: _activity,
      preferredDifficulty: _difficulty,
    );

    try {
      if (!widget.preview) await _userDoc.set({
        'username': result.username,
        'name': result.displayName,
        'bio': result.bio,
        'preferences': {
          'activity': result.preferredActivity,
          'difficulty': result.preferredDifficulty,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      widget.onSave?.call(result);
      Navigator.maybePop(context, result);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: ${e.message ?? e.code}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------- build ----------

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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildIdentityCard(),
                        const SizedBox(height: 16),
                        _buildSecurityCard(),
                        const SizedBox(height: 16),
                        _buildStatsCard(),
                        const SizedBox(height: 16),
                        _buildPreferencesCard(),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _saving ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: forest,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                              forest.withValues(alpha: 0.6),
                              elevation: 0,
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                                : const Text('Save Changes'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          style: TextButton.styleFrom(
                            foregroundColor: forest,
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: CustomPaint(painter: _MountainPainter())),
          // Rounded "sheet" edge the cards sit on.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 32,
              decoration: const BoxDecoration(
                color: cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
            ),
          ),
          Positioned(bottom: 28, child: _buildAvatar()),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: cream,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 62,
              backgroundColor: forest,
              backgroundImage: widget.avatar,
              child: widget.avatar == null
                  ? Text(
                _initials,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: cream,
                ),
              )
                  : null,
            ),
          ),
          if (widget.onChangePhoto != null)
          Positioned(
            right: 0,
            bottom: 4,
            child: Material(
              color: forest,
              shape: const CircleBorder(
                side: BorderSide(color: cream, width: 3),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onChangePhoto,
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.photo_camera, color: Colors.white, size: 22),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityCard() {
    return _SectionCard(
      children: [
        _EditableRow(
          icon: Icons.person,
          label: 'Username',
          value: _username,
          onEdit: () => _editText(
            title: 'Username',
            initial: _username,
            maxLength: 20,
            onDone: (v) => _username = v.replaceAll(RegExp(r'\s+'), ''),
          ),
        ),
        const _RowDivider(),
        _EditableRow(
          icon: Icons.badge,
          label: 'Display Name',
          value: _displayName,
          onEdit: () => _editText(
            title: 'Display Name',
            initial: _displayName,
            onDone: (v) => _displayName = v,
          ),
        ),
        const _RowDivider(),
        _EditableRow(
          icon: Icons.format_quote,
          label: 'Bio',
          value: _bio,
          bold: false,
          onEdit: () => _editText(
            title: 'Bio',
            initial: _bio,
            maxLength: 120,
            maxLines: 3,
            onDone: (v) => _bio = v,
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityCard() {
    return _SectionCard(
      children: [
        const _SectionHeader(icon: Icons.lock, title: 'Account Security'),
        const _RowDivider(),
        _SecurityRow(
          icon: Icons.email,
          label: 'Email Address',
          value: widget.user.email,
          onChange: widget.onChangeEmail ?? _changeEmail,
        ),
        const _RowDivider(),
        _SecurityRow(
          icon: Icons.lock_outline,
          label: 'Password',
          value: '••••••••',
          obscured: true,
          onChange: widget.onChangePassword ?? _changePassword,
        ),
      ],
    );
  }

  Widget _buildStatsCard() {
    final s = widget.stats;
    return _SectionCard(
      children: [
        const _SectionHeader(icon: Icons.terrain, title: 'Trail Stats'),
        const _RowDivider(indent: 0),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 18),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _StatCell(
                    icon: Icons.hiking,
                    value: '${s.hikes}',
                    label: 'Hikes',
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: fieldBorder),
                Expanded(
                  child: _StatCell(
                    icon: Icons.location_on,
                    value: '${_km(s.distanceKm)} km',
                    label: 'Distance',
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: fieldBorder),
                Expanded(
                  child: _StatCell(
                    icon: Icons.emoji_events,
                    value: '${_commas(s.xp)} XP',
                    label: 'Total XP',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreferencesCard() {
    return _SectionCard(
      children: [
        const _SectionHeader(icon: Icons.settings, title: 'Preferences'),
        const _RowDivider(),
        _PrefRow(
          icon: Icons.directions_walk,
          label: 'Preferred Activity',
          trailing: _ChoiceValue(_activity),
          onTap: () => _pickOption(
            title: 'Preferred Activity',
            options: _activities,
            current: _activity,
            onPicked: (v) => _activity = v,
          ),
        ),
        const _RowDivider(),
        _PrefRow(
          icon: Icons.landscape,
          label: 'Preferred Difficulty',
          trailing: _ChoiceValue(_difficulty),
          onTap: () => _pickOption(
            title: 'Preferred Difficulty',
            options: _difficulties,
            current: _difficulty,
            onPicked: (v) => _difficulty = v,
          ),
        ),
        const _RowDivider(),
        StreamBuilder<AppSettings>(
          stream: widget.preview ? null : SettingsService.watch(),
          builder: (context, snapshot) {
            final s = snapshot.data ?? const AppSettings();
            final on =
                [s.inApp, s.hikeReminders, s.questUpdates, s.social]
                    .where((v) => v)
                    .length;
            final summary = on == 4 ? 'On' : (on == 0 ? 'Off' : '$on of 4 on');
            return _PrefRow(
              icon: Icons.notifications,
              label: 'Notifications',
              trailing: _ChoiceValue(summary),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ),
            );
          },
        ),
      ],
    );
  }

  static String _commas(int n) => n
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  static String _km(double d) =>
      d == d.roundToDouble() ? d.toStringAsFixed(0) : d.toStringAsFixed(1);
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fieldBorder.withValues(alpha: 0.6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: children),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  final double indent;
  const _RowDivider({this.indent = 18});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: indent,
    endIndent: indent,
    color: fieldBorder,
  );
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Row(
        children: [
          SizedBox(width: 40, child: Icon(icon, color: forest, size: 26)),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool bold;
  final VoidCallback onEdit;

  const _EditableRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onEdit,
    this.bold = true,
  });

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
        child: Row(
          children: [
            SizedBox(width: 40, child: Icon(icon, color: forest, size: 26)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 13, color: _muted)),
                  const SizedBox(height: 3),
                  Text(
                    isEmpty ? 'Not added' : value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight:
                      bold && !isEmpty ? FontWeight.w700 : FontWeight.w400,
                      color: isEmpty ? _muted : ink,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit $label',
              icon: const Icon(Icons.edit_outlined, color: forest),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool obscured;
  final VoidCallback? onChange;

  const _SecurityRow({
    required this.icon,
    required this.label,
    required this.value,
    this.obscured = false,
    this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        children: [
          SizedBox(width: 40, child: Icon(icon, color: forest, size: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13, color: _muted)),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: ink,
                    letterSpacing: obscured ? 2 : 0,
                    fontWeight: obscured ? FontWeight.w900 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onChange ?? () {},
            style: TextButton.styleFrom(
              backgroundColor: _chip,
              foregroundColor: forest,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCell({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: forest, size: 26),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 13, color: _muted)),
      ],
    );
  }
}

class _PrefRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;
  final VoidCallback onTap;

  const _PrefRow({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 14, 10),
        child: Row(
          children: [
            SizedBox(width: 40, child: Icon(icon, color: forest, size: 26)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 16, color: ink)),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _ChoiceValue extends StatelessWidget {
  final String value;
  const _ChoiceValue(this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(fontSize: 16, color: ink)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: _muted),
        ],
      ),
    );
  }
}

/// Owns its controller so it is disposed only after the dialog is gone.
class _TextEditDialog extends StatefulWidget {
  final String title;
  final String initial;
  final int maxLength;
  final int maxLines;

  const _TextEditDialog({
    required this.title,
    required this.initial,
    required this.maxLength,
    required this.maxLines,
  });

  @override
  State<_TextEditDialog> createState() => _TextEditDialogState();
}

class _TextEditDialogState extends State<_TextEditDialog> {
  late final TextEditingController _controller =
  TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return AlertDialog(
      backgroundColor: fieldFill,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        minLines: 1,
        maxLines: widget.maxLines,
        cursorColor: forest,
        decoration: InputDecoration(
          filled: true,
          fillColor: cream,
          border: border(fieldBorder),
          enabledBorder: border(fieldBorder),
          focusedBorder: border(forest, 1.5),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: forest),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          style: FilledButton.styleFrom(backgroundColor: forest),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Misty mountains + pines, drawn in code so no image asset is needed.
/// Swap for an Image.asset later if you have a proper illustration.
class _MountainPainter extends CustomPainter {
  const _MountainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Path ridge(List<Offset> pts) {
      final p = Path()..moveTo(0, h);
      for (final o in pts) {
        p.lineTo(o.dx * w, o.dy * h);
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    // Far range, palest.
    canvas.drawPath(
      ridge(const [
        Offset(0, .42), Offset(.10, .22), Offset(.22, .04), Offset(.32, .26),
        Offset(.42, .18), Offset(.52, .34), Offset(.64, .20), Offset(.80, .02),
        Offset(.90, .22), Offset(1, .16),
      ]),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF1F3EE), Color(0xFFCFDACF)],
        ).createShader(Offset.zero & size),
    );

    // Middle range.
    canvas.drawPath(
      ridge(const [
        Offset(0, .58), Offset(.14, .40), Offset(.26, .50), Offset(.38, .36),
        Offset(.50, .52), Offset(.62, .40), Offset(.76, .30), Offset(.88, .44),
        Offset(1, .38),
      ]),
      Paint()..color = const Color(0xFFAFC2B4),
    );

    // Near hills.
    canvas.drawPath(
      ridge(const [
        Offset(0, .72), Offset(.18, .62), Offset(.34, .70), Offset(.50, .64),
        Offset(.66, .72), Offset(.82, .60), Offset(1, .66),
      ]),
      Paint()..color = const Color(0xFF8AA393),
    );

    // Pines on both edges.
    final pine = Paint()..color = const Color(0xFF3E5A4B);
    final farPine = Paint()..color = const Color(0xFF5E7A6A);
    _tree(canvas, w * .05, h, h * .55, pine);
    _tree(canvas, w * .14, h, h * .40, farPine);
    _tree(canvas, w * .22, h, h * .28, farPine);
    _tree(canvas, w * .95, h, h * .62, pine);
    _tree(canvas, w * .86, h, h * .44, farPine);
    _tree(canvas, w * .78, h, h * .30, farPine);
  }

  void _tree(Canvas canvas, double x, double baseY, double height, Paint paint) {
    final width = height * .42;
    const tiers = 4;
    for (var i = 0; i < tiers; i++) {
      final top = baseY - height + i * height * .2;
      final bottom = top + height * .38;
      final half = width / 2 * (0.45 + i * 0.18);
      canvas.drawPath(
        Path()
          ..moveTo(x, top)
          ..lineTo(x - half, bottom)
          ..lineTo(x + half, bottom)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MountainPainter oldDelegate) => false;
}