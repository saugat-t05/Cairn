import 'dart:async';

import 'package:cairn/model/hiker.dart';
import 'package:cairn/services/community_service.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Opens the "Request to hike together" sheet for [hiker].
Future<void> showHikeRequestSheet(
  BuildContext context, {
  required Hiker hiker,
  required CommunityService service,
}) async {
  final result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: cream,
    builder: (_) => _HikeRequestSheet(hiker: hiker, service: service),
  );
  if (result == null || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(result)));
}

class _HikeRequestSheet extends StatefulWidget {
  const _HikeRequestSheet({required this.hiker, required this.service});

  final Hiker hiker;
  final CommunityService service;

  @override
  State<_HikeRequestSheet> createState() => _HikeRequestSheetState();
}

class _HikeRequestSheetState extends State<_HikeRequestSheet> {
  final _message = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.service
          .sendRequest(widget.hiker, message: _message.text)
          .timeout(const Duration(seconds: 10));
      if (mounted) {
        Navigator.of(context).pop('Request sent to ${widget.hiker.name}');
      }
    } on TimeoutException {
      // Firestore keeps the request and sends it once the phone is online.
      if (mounted) {
        Navigator.of(context).pop(
          'No connection. Your request will be sent when you are back online.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'Could not send the request. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hike with ${widget.hiker.name}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _message,
            enabled: !_sending,
            minLines: 3,
            maxLines: 5,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Message (optional)',
              hintText: 'Where and when would you like to hike?',
              alignLabelWithHint: true,
              filled: true,
              fillColor: fieldFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: rust)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _sending ? null : _send,
              style: FilledButton.styleFrom(
                backgroundColor: forest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(_sending ? 'Sending...' : 'Send request'),
            ),
          ),
        ],
      ),
    );
  }
}
