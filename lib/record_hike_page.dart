import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'model/trail.dart';
import 'theme/app_colors.dart';
import 'trail_banner.dart';

const _moss = Color(0xFF4C6B57);
const _rust = Color(0xFFC0533A);

/// Where the map opens until live GPS is added: the Kathmandu valley,
/// where all the sample trails are.
const _mapCenter = LatLng(27.7172, 85.3240);

enum _HikeState { idle, running, paused }

/// Record hike screen: a map, a timer and start / pause / stop controls.
///
/// Shown in the Record tab with no [trail], and pushed from a trail's
/// detail page with that [trail]: then the trail's details show at the
/// top and the map opens at its start. Live GPS tracking is not added yet.
class RecordHikePage extends StatefulWidget {
  const RecordHikePage({super.key, this.trail});

  /// The trail being hiked, or null for a free hike.
  final Trail? trail;

  @override
  State<RecordHikePage> createState() => _RecordHikePageState();
}

class _RecordHikePageState extends State<RecordHikePage> {
  final _stopwatch = Stopwatch();
  Timer? _ticker;
  _HikeState _state = _HikeState.idle;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    _stopwatch.start();
    // Redraw the timer every second.
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    setState(() => _state = _HikeState.running);
  }

  void _pause() {
    _stopwatch.stop();
    _ticker?.cancel();
    setState(() => _state = _HikeState.paused);
  }

  Future<void> _stop() async {
    final wasRunning = _state == _HikeState.running;
    if (wasRunning) _pause();

    final finish = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finish this hike?'),
        content: Text('Time on the trail: ${_format(_stopwatch.elapsed)}'),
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
      if (wasRunning) _start();
      return;
    }

    final elapsed = _stopwatch.elapsed;
    // TODO(hike history): save the finished hike here.
    _ticker?.cancel();
    _stopwatch
      ..stop()
      ..reset();
    setState(() => _state = _HikeState.idle);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(
              content: Text(widget.trail == null
                  ? 'Hike finished in ${_format(elapsed)}'
                  : '${widget.trail!.name} finished in ${_format(elapsed)}')));
  }

  @override
  Widget build(BuildContext context) {
    final trail = widget.trail;

    // When opened from a trail, ask before going back mid-hike so the
    // timer is not lost. The Record tab keeps its state, so it needs no check.
    return PopScope(
      canPop: trail == null || _state == _HikeState.idle,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Leave this hike?'),
            content: const Text('The time recorded so far will be lost.'),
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
        if (leave == true && mounted) Navigator.of(context).pop();
      },
      child: _buildScaffold(trail),
    );
  }

  /// Where the map opens: the chosen trail's start, or the valley.
  LatLng get _startPoint {
    final trail = widget.trail;
    if (trail != null && trail.hasStart) {
      return LatLng(trail.startLat!, trail.startLng!);
    }
    return _mapCenter;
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
          if (trail != null) TrailBanner(trail: trail),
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
    final start = _startPoint;
    final zoomIn = widget.trail?.hasStart ?? false;

    return FlutterMap(
      options: MapOptions(
        initialCenter: start,
        initialZoom: zoomIn ? 14 : 12,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.cairn',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: start,
              width: 40,
              height: 40,
              child: Icon(
                zoomIn ? Icons.flag_rounded : Icons.location_on,
                color: _rust,
                size: 40,
              ),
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

/// Formats a duration as h:mm:ss, or mm:ss under an hour.
String _format(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}