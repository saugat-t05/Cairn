import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'login_page.dart';

const _cream = Color(0xFFF8F0E6);
const _forest = Color(0xFF23382F);
const _ink = Color(0xFF1C2721);

/// Shown after sign-in when the user's email is not verified yet.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _cooldown = 0;
  bool _checking = false;
  String? _message;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    // Check automatically every 5 seconds.
    _pollTimer = Timer.periodic(
        const Duration(seconds: 5), (_) => _checkVerified(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkVerified({bool silent = false}) async {
    if (_checking || _user == null) return;
    if (!silent) setState(() => _checking = true);
    try {
      await _user!.reload(); // get the latest emailVerified value
      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser?.emailVerified ?? false) {
        _pollTimer?.cancel();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardPage()),
        );
      } else if (!silent) {
        setState(() => _message =
        'Not verified yet. Open the link in the email, then try again.');
      }
    } catch (_) {
      if (mounted && !silent) {
        setState(() => _message = 'Could not check. Please try again.');
      }
    } finally {
      if (mounted && !silent) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    try {
      await _user?.sendEmailVerification();
      if (!mounted) return;
      setState(() => _message = 'A new verification link was sent.');
      _startCooldown();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _message = e.code == 'too-many-requests'
          ? 'Too many emails sent. Please wait a few minutes.'
          : e.message ?? 'Could not send the email.');
    }
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = _user?.email ?? 'your email';

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.mark_email_unread_outlined,
                      size: 72, color: _forest),
                  const SizedBox(height: 24),
                  const Text(
                    'Verify your email',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w700, color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'We sent a verification link to $email. '
                        'Open it to activate your account.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(_message!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _forest)),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _checking ? null : () => _checkVerified(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _forest,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        _forest.withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: _checking
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                          : const Text('I\'ve verified my email'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _cooldown > 0 ? null : _resend,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _forest,
                        side: const BorderSide(color: _forest),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(_cooldown > 0
                          ? 'Resend email (${_cooldown}s)'
                          : 'Resend email'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _signOut,
                    style: TextButton.styleFrom(foregroundColor: _forest),
                    child: const Text('Use a different account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}