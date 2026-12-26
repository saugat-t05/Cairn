import 'package:cairn/model/hiker.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:cairn/widgets/hiker_avatar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'hiker_profile_screen.dart';

/// Community tab: every verified hiker, updated live.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.service = const CommunityService()});

  final CommunityService service;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  late Stream<List<Hiker>> _hikers = widget.service.watchVerifiedHikers();
  late final Stream<Set<String>> _requestedIds =
      widget.service.watchRequestedIds();
  bool _addingSamples = false;

  void _retry() =>
      setState(() => _hikers = widget.service.watchVerifiedHikers());

  Future<void> _addSampleHikers() async {
    setState(() => _addingSamples = true);
    try {
      await widget.service.addSampleHikers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add hikers: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _addingSamples = false);
    }
  }

  void _openProfile(Hiker hiker) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          HikerProfileScreen(hiker: hiker, service: widget.service),
    ),
  );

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
            child: StreamBuilder<List<Hiker>>(
              stream: _hikers,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Message(
                    text: 'Could not load hikers.',
                    action: 'Try again',
                    onAction: _retry,
                  );
                }
                final hikers = snapshot.data;
                if (hikers == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: forest),
                  );
                }
                if (hikers.isEmpty) {
                  return _Message(
                    text: 'No verified hikers yet.',
                    action: kDebugMode ? 'Add sample hikers' : null,
                    onAction: _addingSamples ? null : _addSampleHikers,
                  );
                }
                return StreamBuilder<Set<String>>(
                  stream: _requestedIds,
                  builder: (context, requested) =>
                      _buildList(hikers, requested.data ?? const {}),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<Hiker> hikers, Set<String> requestedIds) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      itemCount: hikers.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return const Text(
            'Find people to hike with',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          );
        }
        final hiker = hikers[index - 1];
        return _HikerCard(
          hiker: hiker,
          requested: requestedIds.contains(hiker.id),
          onTap: () => _openProfile(hiker),
        );
      },
    );
  }
}

/// Centred text with an optional button, for the empty and error states.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: const TextStyle(color: Colors.black54)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: forest),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

class _HikerCard extends StatelessWidget {
  const _HikerCard({
    required this.hiker,
    required this.requested,
    required this.onTap,
  });

  final Hiker hiker;
  final bool requested;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fieldFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: fieldBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              HikerAvatar(hiker: hiker),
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
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 16,
                          color: flame,
                          semanticLabel: 'Verified',
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        'Level ${hiker.level}',
                        if (hiker.area.isNotEmpty) hiker.area,
                      ].join(' · '),
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (requested)
                const Text(
                  'Requested',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: moss,
                  ),
                )
              else
                const Icon(Icons.chevron_right, color: Colors.black45),
            ],
          ),
        ),
      ),
    );
  }
}
