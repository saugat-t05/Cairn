import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../model/record_hike.dart';
import '../model/trail.dart';
import '../services/hike_service.dart';
import '../theme/app_colors.dart';

const _moss = Color(0xFF4C6B57);
const _rust = Color(0xFFC0533A);

/// Where the map opens until the phone gives us its location: the Kathmandu
/// valley, where all the sample trails are.
const _mapCenter = LatLng(27.7172, 85.3240);

/// GPS fixes less accurate than this (in metres) are ignored. They make the
/// route jump around and the distance drift. Raise it if the emulator or a
/// phone indoors never records anything.
const _maxAccuracyMeters = 30.0;

/// Movements smaller than this (in metres) are ignored: standing still still
/// jitters by a few metres.
const _minStepMeters = 3.0;

enum _HikeState { idle, running, paused }

/// Record hike screen: a map, a timer, live distance and start / pause / stop
/// controls, using the phone's real GPS location.
///
/// Shown in the Record tab with no [trail], and pushed from a trail's
/// detail page with that [trail].
class RecordHikePage extends StatefulWidget {
  const RecordHikePage({super.key, this.trail});

  /// The trail being hiked, or null for a free hike.
  final Trail? trail;

  @override
  State<RecordHikePage> createState() => _RecordHikePageState();
}

class _RecordHikePageState extends State<RecordHikePage> {
  final _stopwatch = Stopwatch();
  final _mapController = MapController();
  Timer? _ticker;
  StreamSubscription<Position>? _positionSub;
  _HikeState _state = _HikeState.idle;

  /// The route so far. Every pause/resume starts a new segment.
  final List<List<LatLng>> _segments = [];
  double _distanceMeters = 0;

  /// The user's latest known position, shown as the blue dot.
  LatLng? _current;

  bool _mapReady = false;
  bool _starting = false;

  double get _distanceKm => _distanceMeters / 1000;

  @override
  void initState() {
    super.initState();
    _showStartingPosition();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- location

  /// Centres the map on the user when the screen opens, but only if location
  /// permission was already given. The permission prompt itself waits for the
  /// Start button.
  Future<void> _showStartingPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() => _current = point);
      _moveMap(point, zoom: 15);
    } catch (_) {
      // No fix yet: the map just stays on its default area.
    }
  }

  /// Checks that location is on and allowed, asking the user if needed.
  /// Returns true when it is safe to start recording.
  Future<bool> _ensureLocationAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return false;
      await _showLocationDialog(
        title: 'Location is off',
        message: 'Turn on location services so Cairn can record your route.',
        onOpenSettings: Geolocator.openLocationSettings,
      );
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted) return false;

    if (permission == LocationPermission.deniedForever) {
      await _showLocationDialog(
        title: 'Location permission needed',
        message:
        'Allow location for Cairn in your phone settings to record a hike.',
        onOpenSettings: Geolocator.openAppSettings,
      );
      return false;
    }
    if (permission == LocationPermission.denied) {
      _showMessage('Cairn needs location permission to record your route.');
      return false;
    }
    return true;
  }

  Future<void> _showLocationDialog({
    required String title,
    required String message,
    required Future<bool> Function() onOpenSettings,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not now'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: forest),
            onPressed: () {
              Navigator.pop(ctx);
              onOpenSettings();
            },
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }

  void _listenToPosition() {
    _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // only report after moving at least 5 m
      ),
    ).listen(
      _onPosition,
      onError: (_) =>
          _showMessage('Lost the GPS signal. Try moving to an open area.'),
    );
  }

  void _onPosition(Position position) {
    if (_state != _HikeState.running) return;
    if (position.accuracy > _maxAccuracyMeters) return;

    final point = LatLng(position.latitude, position.longitude);
    final segment = _segments.last;

    if (segment.isNotEmpty) {
      final step = Geolocator.distanceBetween(
        segment.last.latitude,
        segment.last.longitude,
        point.latitude,
        point.longitude,
      );
      if (step < _minStepMeters) return;
      _distanceMeters += step;
    }

    segment.add(point);
    setState(() => _current = point);
    _moveMap(point);
  }

  void _moveMap(LatLng point, {double? zoom}) {
    if (!_mapReady) return;
    _mapController.move(point, zoom ?? _mapController.camera.zoom);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ------------------------------------------------------------ hike controls

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      if (!await _ensureLocationAccess()) return;
      if (!mounted) return;

      _stopwatch.start();
      // Redraw the timer every second.
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });

      // A new segment, so a pause never draws a line across the map and the
      // distance walked while paused is not counted.
      _segments.add(<LatLng>[]);
      _listenToPosition();
      setState(() => _state = _HikeState.running);
    } finally {
      _starting = false;
    }
  }

  void _pause() {
    _stopwatch.stop();
    _ticker?.cancel();
    _positionSub?.cancel();
    _positionSub = null;
    setState(() => _state = _HikeState.paused);
  }

  Future<void> _stop() async {
    final wasRunning = _state == _HikeState.running;
    if (wasRunning) _pause();

    final finish = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finish this hike?'),
        content: Text(
          'Distance: ${_distanceKm.toStringAsFixed(2)} km\n'
              'Time on the trail: ${_format(_stopwatch.elapsed)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: forest),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finish'),
          ),
        ],
      ),
    );
    if (!mounted) return;

    if (finish != true) {
      if (wasRunning) unawaited(_start());
      return;
    }

    final hike = RecordedHike(
      distanceKm: _distanceKm,
      duration: _stopwatch.elapsed,
      finishedAt: DateTime.now(),
      route: [for (final s in _segments) List<LatLng>.of(s)],
      trailId: widget.trail?.id,
      trailName: widget.trail?.name,
    );

    _ticker?.cancel();
    _positionSub?.cancel();
    _positionSub = null;
    _stopwatch
      ..stop()
      ..reset();
    setState(() {
      _state = _HikeState.idle;
      _segments.clear();
      _distanceMeters = 0;
    });

    await _saveHike(hike);
  }

  /// Saves [hike]. If that fails (for example with no internet), the user can
  /// try again, so the hike is not lost.
  Future<void> _saveHike(RecordedHike hike) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Sign in to save your hike.');
      return;
    }
    if (hike.distanceKm < kMinHikeKm) {
      _showMessage('That hike was too short to save.');
      return;
    }

    while (true) {
      final HikeSaveResult result;
      try {
        result = await HikeService.saveHike(uid: uid, hike: hike);
      } catch (e) {
        debugPrint('Could not save hike: $e');
        if (!mounted || !await _askToRetrySave()) return;
        continue;
      }

      _showMessage(
        'Hike saved: ${hike.distanceKm.toStringAsFixed(2)} km '
            'in ${_format(hike.duration)}. +${result.xp.xpEarned} XP',
      );
      return;
    }
  }

  Future<bool> _askToRetrySave() async {
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Hike not saved'),
        content: const Text('Check your internet connection and try again.'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _rust),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Discard hike'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: forest),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
    return retry == true && mounted;
  }

  // ----------------------------------------------------------------- screen

  @override
  Widget build(BuildContext context) {
    final trail = widget.trail;

    // When opened from a trail, ask before going back mid-hike so the
    // recording is not lost. The Record tab keeps its state, so it needs no check.
    return PopScope(
      canPop: trail == null || _state == _HikeState.idle,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Leave this hike?'),
            content: const Text('The hike recorded so far will be lost.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Stay'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: _rust),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Leave'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.of(context).pop();
      },
      child: _buildScaffold(trail),
    );
  }

  Widget _buildScaffold(Trail? trail) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(trail?.name ?? 'Record a hike',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: _buildMap(),
              ),
            ),
          ),
          _buildPanel(),
        ],
      ),
    );
  }

  Widget _buildMap() {
    final current = _current;
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: current ?? _mapCenter,
        initialZoom: current == null ? 12 : 15,
        onMapReady: () {
          _mapReady = true;
          final latest = _current;
          if (latest != null) _mapController.move(latest, 15);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.cairn',
        ),
        PolylineLayer(
          polylines: [
            for (final segment in _segments)
              if (segment.length > 1)
                Polyline(
                  points: List<LatLng>.of(segment),
                  strokeWidth: 5,
                  color: forest,
                ),
          ],
        ),
        if (current != null)
          MarkerLayer(
            markers: [
              Marker(
                point: current,
                width: 24,
                height: 24,
                child: const _LocationDot(),
              ),
            ],
          ),
        SimpleAttributionLayer(
          builder: (_) => const Text('© OpenStreetMap contributors',
              style: TextStyle(fontSize: 11)),
        ),
      ],
    );
  }

  Widget _buildPanel() {
    final trail = widget.trail;
    final status = switch (_state) {
      _HikeState.idle => 'Ready to start',
      _HikeState.running => 'Recording',
      _HikeState.paused => 'Paused',
    };
    final statusColor = switch (_state) {
      _HikeState.idle => Colors.black54,
      _HikeState.running => _moss,
      _HikeState.paused => flame,
    };

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        children: [
          Text(
            status,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _format(_stopwatch.elapsed),
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_distanceKm.toStringAsFixed(2)} km',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (trail != null)
            Text(
              'of ${trail.distanceKm.toStringAsFixed(1)} km trail',
              style: const TextStyle(color: Colors.black54),
            ),
          const SizedBox(height: 16),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    if (_state == _HikeState.idle) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _start,
          style: _buttonStyle(forest),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Start hike', style: _buttonText),
        ),
      );
    }

    final running = _state == _HikeState.running;
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: running ? _pause : _start,
            style: _buttonStyle(running ? flame : forest),
            icon: Icon(
                running ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(running ? 'Pause' : 'Resume', style: _buttonText),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: _stop,
            style: _buttonStyle(_rust),
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop', style: _buttonText),
          ),
        ),
      ],
    );
  }

  static const _buttonText =
  TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

  ButtonStyle _buttonStyle(Color color) => FilledButton.styleFrom(
    backgroundColor: color,
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  );
}

/// The blue dot showing where the user is.
class _LocationDot extends StatelessWidget {
  const _LocationDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2F7DE1),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
    );
  }
}

/// Formats a duration as h:mm:ss, or mm:ss under an hour.
String _format(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}