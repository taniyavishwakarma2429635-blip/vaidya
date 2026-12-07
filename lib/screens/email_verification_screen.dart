import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../widgets/primary_button.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import '../services/user_session.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// EMAIL VERIFICATION SCREEN
/// Shown right after signup, or when a returning user tries to log in
/// before verifying their email. Blocks access to the rest of the app
/// (HomeScreen) until `user.emailVerified` comes back true.
/// ─────────────────────────────────────────────────────────────────────────
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  static const int _cooldownSeconds = 60;

  int _secondsRemaining = 0;
  Timer? _cooldownTimer;
  bool _isChecking = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startCooldown(); // the verification email was already sent on signup
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _secondsRemaining = _cooldownSeconds);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _resendEmail() async {
    setState(() => _isResending = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      await user?.sendEmailVerification();
      _startCooldown();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification email resent — check your inbox.')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not resend the email. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _checkVerified() async {
    setState(() => _isChecking = true);
    try {
      // Firebase caches the emailVerified flag locally — reload() forces
      // a fresh fetch from the server so a just-clicked verification link
      // is actually reflected here.
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;

      if (!mounted) return;

      if (user != null && user.emailVerified) {
        UserSession.setFromLogin(email: user.email ?? '');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Still not verified — please check your inbox first.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _signOutAndReturnToLogin() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? 'your email';

    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: VaidyaAppColors.emerald.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mark_email_unread_rounded,
                    color: VaidyaAppColors.emerald, size: 40),
              ),
              const SizedBox(height: 24),
              const Text(
                'Verify your email',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: VaidyaAppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                'Verification email sent! Please check your inbox and verify '
                '$email before logging in.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: VaidyaAppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                label: 'I\'ve verified — Continue',
                onPressed: _checkVerified,
                isLoading: _isChecking,
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: (_secondsRemaining > 0 || _isResending) ? null : _resendEmail,
                child: Text(
                  _secondsRemaining > 0
                      ? 'Resend verification email (${_secondsRemaining}s)'
                      : (_isResending ? 'Sending...' : 'Resend verification email'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _secondsRemaining > 0
                        ? VaidyaAppColors.textSecondary
                        : VaidyaAppColors.deepTeal,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _signOutAndReturnToLogin,
                child: const Text(
                  'Use a different account',
                  style: TextStyle(fontSize: 12, color: VaidyaAppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}