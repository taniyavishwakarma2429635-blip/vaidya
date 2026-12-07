import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/health_dashboard_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/doctor_list_screen.dart';
import 'screens/doctor_profile_screen.dart';
import 'screens/subscription_screen.dart';
import 'screens/payment_screen.dart';
import 'screens/document_scanner_screen.dart';
import 'screens/risk_assessment_screen.dart';
import 'screens/emergency_sos_screen.dart';
import 'screens/video_call_screen.dart';
import 'screens/lab_report_simplifier_screen.dart';
import 'screens/medicine_cabinet_screen.dart';
import 'screens/emergency_qr_vault_screen.dart';
import 'screens/voice_assistant_screen.dart';
import 'screens/first_aid_guide_screen.dart';
import 'screens/nearby_doctors_screen.dart';
import 'screens/nearby_hospitals_screen.dart';
import 'screens/diet_planner_screen.dart';
import 'screens/profile_screen.dart';

void main() {
  runApp(const VaidyaApp());
}

class VaidyaApp extends StatelessWidget {
  const VaidyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vaidya',
      debugShowCheckedModeBanner: false,
      theme: buildVaidyaTheme(),
      // On a wide desktop browser, this centers the app in a phone-sized
      // frame instead of stretching every screen edge-to-edge. On an actual
      // phone (or narrow window) it has no visible effect.
      builder: (context, child) {
        return Container(
          color: const Color(0xFFE9EDF3),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: child,
            ),
          ),
        );
      },
      initialRoute: '/splash',

      // ── Simple routes: screens that take no required constructor args ──
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const HomeScreen(),
        '/health-dashboard': (context) => const HealthDashboardScreen(),
        '/chatbot': (context) => const ChatbotScreen(),
        '/doctor-list': (context) => const DoctorListScreen(),
        '/subscription': (context) => const SubscriptionScreen(),
        '/document-scanner': (context) => const DocumentScannerScreen(),
        '/risk-assessment': (context) => const RiskAssessmentScreen(),
        '/emergency-sos': (context) => const EmergencySosScreen(),
        '/video-call': (context) => const VideoCallScreen(),
        '/lab-report': (context) => const LabReportSimplifierScreen(),
        '/medicine-cabinet': (context) => const MedicineCabinetScreen(),
        '/emergency-qr-vault': (context) => const EmergencyQrVaultScreen(),
        '/voice-assistant': (context) => const VoiceAssistantScreen(),
        '/first-aid-guide': (context) => const FirstAidGuideScreen(),
        '/nearby-doctors': (context) => const NearbyDoctorsScreen(),
        '/nearby-hospitals': (context) => const NearbyHospitalsScreen(),
        '/diet-planner': (context) => const DietPlannerScreen(),
        '/profile': (context) => const ProfileScreen(),
      },

      // ── Parameterized routes: screens that NEED data passed in ──
      // Use Navigator.pushNamed(context, '/doctor-profile', arguments: {...})
      // See the usage examples in the comment block at the bottom of this file.
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/doctor-profile':
            final args = settings.arguments as Map<String, dynamic>? ?? {};
            return MaterialPageRoute(
              builder: (context) => DoctorProfileScreen(
                name: args['name'] as String? ?? 'Doctor',
                specialization: args['specialization'] as String? ?? 'General',
                rating: args['rating'] as double? ?? 4.5,
                experienceYears: args['experienceYears'] as int? ?? 5,
                hospital: args['hospital'] as String? ?? 'Vaidya Partner Hospital',
              ),
            );

          case '/payment':
            final args = settings.arguments as Map<String, dynamic>? ?? {};
            return MaterialPageRoute(
              builder: (context) => PaymentScreen(
                planTitle: args['planTitle'] as String? ?? 'Consultation',
                amount: args['amount'] as String? ?? '₹300',
              ),
            );

          case '/doctor-list-filtered':
            final args = settings.arguments as Map<String, dynamic>? ?? {};
            return MaterialPageRoute(
              builder: (context) => DoctorListScreen(
                initialFilter: args['initialFilter'] as String?,
              ),
            );

          default:
            // Unknown route — fall back to Splash rather than crashing.
            return MaterialPageRoute(builder: (context) => const SplashScreen());
        }
      },
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────
/// USAGE EXAMPLES (reference only — safe to delete once you've wired real
/// navigation calls throughout your screens):
///
/// Simple route:
///   Navigator.pushNamed(context, '/chatbot');
///
/// Route with arguments:
///   Navigator.pushNamed(
///     context,
///     '/doctor-profile',
///     arguments: {
///       'name': 'Dr. Meera Shah',
///       'specialization': 'Cardiology',
///       'rating': 4.9,
///       'experienceYears': 12,
///       'hospital': 'City Heart Institute',
///     },
///   );
///
///   Navigator.pushNamed(
///     context,
///     '/payment',
///     arguments: {'planTitle': 'Annual Plan', 'amount': '₹1,499'},
///   );
/// ─────────────────────────────────────────────────────────────────────────