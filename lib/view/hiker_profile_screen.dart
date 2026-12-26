import 'package:cairn/model/hiker.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:cairn/widgets/hiker_avatar.dart';
import 'package:flutter/material.dart';

import 'hike_request_sheet.dart';

/// Public profile of another hiker, opened from the Community tab.
class HikerProfileScreen extends StatefulWidget {
  const HikerProfileScreen({
    super.key,
    required this.hiker,
    this.service = const CommunityService(),
  });

  final Hiker hiker;
  final CommunityService service;

  @override
  State<HikerProfileScreen> createState() => _HikerProfileScreenState();
}

class _HikerProfileScreenState extends State<HikerProfileScreen> {
  late final Stream<Set<String>> _requestedIds =
      widget.service.watchRequestedIds();

  Hiker get hiker => widget.hiker;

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
          'Hiker profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildStats(),
                  if (hiker.bio.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _InfoCard(title: 'About', text: hiker.bio),
                  ],
                  if (hiker.difficulty.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _InfoCard(
                      title: 'Preferred difficulty',
                      text: hiker.difficulty,
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildRequestButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Off until we know whether a request was already sent, so the same hiker
  /// cannot be asked twice.
  Widget _buildRequestButton() {
    return StreamBuilder<Set<String>>(
      stream: _requestedIds,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Could not check your requests. Please try again later.',
            textAlign: TextAlign.center,
            style: TextStyle(color: rust),
          );
        }
        final requested = snapshot.data?.contains(hiker.id) ?? false;
        return SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: !snapshot.hasData || requested
                ? null
                : () => showHikeRequestSheet(
                    context,
                    hiker: hiker,
                    service: widget.service,
                  ),
            style: FilledButton.styleFrom(
              backgroundColor: forest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(requested ? Icons.check : Icons.hiking),
            label: Text(
              requested ? 'Request sent' : 'Request to hike together',
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        HikerAvatar(hiker: hiker, radius: 48),
        const SizedBox(height: 16),
        Text(
          hiker.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        if (hiker.area.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            hiker.area,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
        if (hiker.verified) ...[
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified, size: 18, color: flame),
              SizedBox(width: 6),
              Text(
                'Verified hiker',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        _StatTile(
          icon: Icons.star_outline,
          value: '${hiker.level}',
          label: 'Level',
        ),
        const SizedBox(width: 12),
        _StatTile(
          icon: Icons.terrain,
          value: '${hiker.totalHikes}',
          label: 'Hikes',
        ),
        const SizedBox(width: 12),
        _StatTile(
          icon: Icons.route,
          value: hiker.totalDistanceKm.toStringAsFixed(1),
          label: 'km hiked',
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: fieldFill,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: fieldBorder),
);

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            Icon(icon, color: forest, size: 28),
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
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 15, color: ink)),
        ],
      ),
    );
  }
}
