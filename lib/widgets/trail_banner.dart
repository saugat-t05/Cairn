import 'package:flutter/material.dart';

import 'package:cairn/model/trail.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:cairn/view/trails.dart' show difficultyColor;

/// Card at the top of the Record screen showing the trail being hiked:
/// where it is, how hard it is, its length, climb and usual time.
class TrailBanner extends StatelessWidget {
  const TrailBanner({super.key, required this.trail});

  final Trail trail;

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(trail.difficulty);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  trail.difficulty,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (trail.location.isNotEmpty)
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 14, color: Colors.black45),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          trail.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Fact(
                icon: Icons.route,
                value: '${_formatNumber(trail.distanceKm)} km',
                label: 'Distance',
              ),
              _Fact(
                icon: Icons.trending_up,
                value: '${trail.elevationGainM} m',
                label: 'Climb',
              ),
              _Fact(
                icon: Icons.schedule,
                value: trail.durationHours > 0
                    ? '${_formatNumber(trail.durationHours)} h'
                    : '-',
                label: 'Usual time',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18, color: forest),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: ink,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);