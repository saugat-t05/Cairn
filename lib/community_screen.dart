import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';



class _Hiker {
  final String name;
  final String level;
  final String area;
  final bool verified;
  const _Hiker(this.name, this.level, this.area, {this.verified = true});
}

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  // Placeholder data. Replace with Firestore later.
  static const _hikers = [
    _Hiker('Aarav Sharma', 'Level 6', 'Kathmandu'),
    _Hiker('Maya Gurung', 'Level 4', 'Pokhara'),
    _Hiker('Sam Thapa', 'Level 2', 'Lalitpur', verified: false),
  ];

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
          'Community',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                const Text(
                  'Find people to hike with',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                for (final h in _hikers) ...[
                  _HikerCard(hiker: h),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HikerCard extends StatelessWidget {
  final _Hiker hiker;
  const _HikerCard({required this.hiker});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: forest,
            child: Text(
              hiker.name[0],
              style: const TextStyle(color: cream, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        hiker.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                    if (hiker.verified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, size: 16, color: flame),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${hiker.level} · ${hiker.area}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: forest,
              side: const BorderSide(color: forest),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }
}