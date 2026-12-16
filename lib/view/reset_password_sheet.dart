import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _cream = Color(0xFFF8F0E6);
const _forest = Color(0xFF23382F);
const _ink = Color(0xFF1C2721);
const _fieldFill = Color(0xFFFFFDF7);
const _fieldBorder = Color(0xFFE3D9CB);

/// Opens the "Reset password" sheet from the bottom of the screen.
Future<void> showResetPasswordSheet(BuildContext context,
    {String initialEmail = ''}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: _cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => ResetPasswordSheet(initialEmail: initialEmail),
  );
}

class ResetPasswordSheet extends StatefulWidget {
  const ResetPasswordSheet({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends State<ResetPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController =
  TextEditingController(text: widget.initialEmail.trim());
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: _emailController.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = switch (e.code) {
        'invalid-email' => 'That email address is not valid.',
        'user-not-found' => 'No account uses this email.',
        'too-many-requests' =>
        'Too many attempts. Please wait and try again.',
        'network-request-failed' =>
        'No internet connection. Please try again.',
        _ => e.message ?? 'Could not send the email. Please try again.',
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
      child: _sent ? _buildSent() : _buildForm(),
    );
  }

  Widget _buildSent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.mark_email_read_outlined, size: 56, color: _forest),
        const SizedBox(height: 16),
        const Text(
          'Check your email',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a reset link to ${_emailController.text.trim()}. '
              'Open it to choose a new password, then sign in with it here. '
              'Check your spam folder if you can\'t find it.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 24),
        _button('Back to sign in', () => Navigator.of(context).pop()),
      ],
    );
  }

  Widget _buildForm() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Reset password',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: _ink),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter your account email and we\'ll send you a link to set a new password.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _emailController,
            autofocus: widget.initialEmail.isEmpty,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _loading ? null : _send(),
            decoration: InputDecoration(
              hintText: 'abc@gmail.com',
              hintStyle: const TextStyle(color: Colors.black38),
              filled: true,
              fillColor: _fieldFill,
              enabledBorder: border(_fieldBorder),
              focusedBorder: border(_forest),
              errorBorder: border(Colors.red.shade400),
              focusedErrorBorder: border(Colors.red.shade400),
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          ],
          const SizedBox(height: 20),
          _button('Send reset link', _loading ? null : _send,
              loading: _loading),
        ],
      ),
    );
  }

  Widget _button(String text, VoidCallback? onPressed, {bool loading = false}) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _forest.withValues(alpha: 0.6),
          elevation: 0,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: loading
            ? const SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2.5, color: Colors.white),
        )
            : Text(text),
      ),
    );
  }
}