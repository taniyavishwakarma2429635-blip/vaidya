import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../theme/app_theme.dart';
import '../services/user_session.dart';
import 'login_screen.dart';
import 'home_screen.dart';

/// First screen the user sees. Logo fades + scales in on the teal gradient
/// background. After 2 seconds it opens Home if the user is already logged
/// in, otherwise the Login screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// SingleTickerProviderStateMixin gives us the `vsync` a single
// AnimationController needs — required so the animation ticks in sync with
// the screen's frame rate instead of running as a plain untethered timer.
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    // Without calling forward() here, the controller sits at its initial
    // value (0) forever and the animation never actually plays — this line
    // is what starts it.
    _controller.forward();

    _goNext();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Waits for the splash animation, loads the saved login, then opens
  /// Home (already logged in) or Login (not logged in).
  Future<void> _goNext() async {
    await Future.delayed(const Duration(seconds: 2));
    await UserSession.restore();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            UserSession.isLoggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    // Safe Lottie pattern: if the animation JSON asset
                    // doesn't exist (or fails to parse), errorBuilder
                    // shows a static fallback instead of crashing the
                    // screen. Add a real file at
                    // assets/animations/health_pulse.json (and list it
                    // under pubspec.yaml -> flutter -> assets) to replace
                    // the static logo with an actual Lottie animation.
                    child: Lottie.asset(
                      'assets/animations/health_pulse.json',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          'assets/images/vaidya_logo.png',
                          fit: BoxFit.contain,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Vaidya',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your health, guided intelligently',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.85),
                    ),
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