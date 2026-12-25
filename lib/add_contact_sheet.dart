import 'package:cairn/model/emergency_contact.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Opens the form. Returns the contact, or null if the user closes it.
Future<EmergencyContact?> showAddContactSheet(BuildContext context) =>
    showModalBottomSheet<EmergencyContact>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: cream,
      builder: (_) => const _AddContactSheet(),
    );

class _AddContactSheet extends StatefulWidget {
  const _AddContactSheet();

  @override
  State<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<_AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _checkName(String? value) =>
      (value ?? '').trim().isEmpty ? 'Enter a name' : null;

  String? _checkPhone(String? value) {
    // Spaces and dashes are fine, so ignore them when checking.
    final phone = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (phone.isEmpty) return 'Enter a phone number';
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      EmergencyContact(name: _name.text.trim(), phone: _phone.text.trim()),
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: forest),
    filled: true,
    fillColor: fieldFill,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: fieldBorder),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add emergency contact',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              validator: _checkName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: _decoration('Name', Icons.person_outline),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              validator: _checkPhone,
              keyboardType: TextInputType.phone,
              decoration: _decoration('Phone number', Icons.phone_outlined),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save contact'),
            ),
          ],
        ),
      ),
    );
  }
}