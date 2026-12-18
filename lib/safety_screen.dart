import 'package:cairn/model/emergency_contact.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'add_contact_sheet.dart';
import 'emergency_contact_service.dart';

/// Safety screen: SOS button and emergency contacts.
class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  Future<void> _addContact(BuildContext context) async {
    final contact = await showAddContactSheet(context);
    if (contact == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await EmergencyContactService.add(contact);
      messenger.showSnackBar(
        SnackBar(content: Text('${contact.name} saved')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Check your connection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Safety',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        // The SOS button and the list both use the saved contacts.
        child: StreamBuilder<List<EmergencyContact>>(
          stream: EmergencyContactService.watch(),
          builder: (context, snapshot) {
            final contacts = snapshot.data ?? const <EmergencyContact>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _SosCard(
                  contacts: contacts,
                  onAddContact: () => _addContact(context),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Emergency contacts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                if (snapshot.hasError)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Could not load your contacts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                else if (!snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(color: forest),
                    ),
                  )
                else
                  _ContactsList(contacts: contacts),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _addContact(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add contact'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: forest,
                    side: const BorderSide(color: forest),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SosCard extends StatelessWidget {
  final List<EmergencyContact> contacts;
  final VoidCallback onAddContact;
  const _SosCard({required this.contacts, required this.onAddContact});

  /// SOS with no contact saved: explain why, and offer to add one.
  Future<void> _askForContact(BuildContext context) async {
    final add = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('No emergency contact'),
        content: const Text(
          'SOS needs someone to text. Add an emergency contact first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: forest),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: forest),
            child: const Text('Add contact'),
          ),
        ],
      ),
    );
    if (add == true) onAddContact();
  }

  /// Opens the phone's messages app with a help text to the first contact.
  Future<void> _sendSos(BuildContext context) async {
    final contact = contacts.first;
    // Spaces and dashes are removed so the messages app reads the number.
    final phone = contact.phone.replaceAll(RegExp(r'[\s-]'), '');
    const message = 'SOS! I need help on the trail. '
        'This is an emergency message from the Cairn app.';
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      query: 'body=${Uri.encodeComponent(message)}',
    );
    final messenger = ScaffoldMessenger.of(context);
    bool opened;
    try {
      opened = await launchUrl(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open your messages app.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasContact = contacts.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Need help on the trail?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasContact
                ? 'SOS will open a text message to ${contacts.first.name}.'
                : 'Add an emergency contact to use SOS.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            // With no contact saved, SOS asks the user to add one.
            onPressed: hasContact
                ? () => _sendSos(context)
                : () => _askForContact(context),
            icon: const Icon(Icons.sos),
            label: const Text('SOS'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactsList extends StatelessWidget {
  final List<EmergencyContact> contacts;
  const _ContactsList({required this.contacts});

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) return const _NoContactsCard();
    return Column(
      children: [
        for (final contact in contacts) ...[
          _ContactCard(contact: contact),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  final EmergencyContact contact;
  const _ContactCard({required this.contact});

  Future<void> _delete(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete contact?'),
        content: Text('${contact.name} will be removed from your contacts.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: forest),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await EmergencyContactService.delete(contact.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${contact.name} deleted')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete. Check your connection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: forest,
            child: Text(
              contact.name.isEmpty ? '?' : contact.name[0].toUpperCase(),
              style: const TextStyle(color: cream, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  contact.phone,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _delete(context),
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _NoContactsCard extends StatelessWidget {
  const _NoContactsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fieldBorder),
      ),
      child: const Column(
        children: [
          Icon(Icons.contact_phone_outlined, size: 40, color: forest),
          SizedBox(height: 8),
          Text(
            'No emergency contacts yet',
            style: TextStyle(fontWeight: FontWeight.w600, color: ink),
          ),
        ],
      ),
    );
  }
}