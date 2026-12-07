import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/glow_badge.dart';
import 'chatbot_screen.dart';
import 'doctor_list_screen.dart';
import '../services/user_session.dart';
import 'document_scanner_screen.dart';
import 'emergency_sos_screen.dart';
import 'voice_assistant_screen.dart';
import 'first_aid_guide_screen.dart';
import 'lab_report_simplifier_screen.dart';
import 'medicine_cabinet_screen.dart';
import 'emergency_qr_vault_screen.dart';
import 'diet_planner_screen.dart';
import 'profile_screen.dart';
import 'prescription_reader_screen.dart';
import 'water_tracker_screen.dart';
import 'medicine_reminders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // TODO: replace with real values from backend / auth / sensors.
  static const int stepGoal = 10000;
  static const int caloriesBurned = 320;
  static const double distanceKm = 4.3;

  int _todaySteps = 0;
  bool _pedometerAvailable = true;
  StreamSubscription<StepCount>? _stepSubscription;

  /// Greeting that matches the time of day.
  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'GOOD MORNING';
    if (h < 17) return 'GOOD AFTERNOON';
    if (h < 21) return 'GOOD EVENING';
    return 'GOOD NIGHT';
  }

  @override
  void initState() {
    super.initState();
    _initPedometer();
  }

  @override
  void dispose() {
    _stepSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initPedometer() async {
    final status = await Permission.activityRecognition.request();
    if (!status.isGranted) {
      if (mounted) setState(() => _pedometerAvailable = false);
      return;
    }

    _stepSubscription = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: (_) {
        if (mounted) setState(() => _pedometerAvailable = false);
      },
      cancelOnError: true,
    );
  }

  /// The device sensor reports a cumulative step count since the phone last
  /// booted, not "steps today". So we store a baseline the first time we
  /// see a reading each calendar day, and today's steps = current - baseline.
  Future<void> _onStepCount(StepCount event) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';
    final savedDay = prefs.getString('pedometer_day');

    int baseline;
    if (savedDay != todayKey) {
      // First reading of a new day — reset the baseline to the current
      // cumulative count so today starts at 0.
      baseline = event.steps;
      await prefs.setString('pedometer_day', todayKey);
      await prefs.setInt('pedometer_baseline', baseline);
    } else {
      baseline = prefs.getInt('pedometer_baseline') ?? event.steps;
    }

    final todaySteps = (event.steps - baseline).clamp(0, 1000000);
    if (mounted) {
      setState(() {
        _todaySteps = todaySteps;
        _pedometerAvailable = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.indigoDark,
      body: Stack(
        children: [
          // Gradient background fills the whole screen
          Container(
            decoration: const BoxDecoration(gradient: AppColors.indigoGradient),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    children: [
                      _buildTopBar(context),
                      const SizedBox(height: 18),
                      _buildActivityRing(),
                      const SizedBox(height: 22),
                    ],
                  ),
                ),
                // White rounded "sheet" holding the scrollable content
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FC),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAIChatCard(context),
                          const SizedBox(height: 16),
                          _buildPremiumCard(context),
                          const SizedBox(height: 24),
                          _buildServicesGrid(context),
                          const SizedBox(height: 26),
                          _buildMoreToolsSection(context),
                          const SizedBox(height: 26),
                          _buildDoctorsSection(context),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildFloatingNav(context),
    );
  }

  // ---------------- Top bar ----------------
  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: Colors.white.withOpacity(0.7),
                  )),
              const SizedBox(height: 3),
              Text(UserSession.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  )),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Emergency SOS — always visible, highest priority action
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EmergencySosScreen()),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sos_rounded, color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const MedicineRemindersScreen()),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_none_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                ),
                child: const Icon(Icons.person, color: AppColors.indigoDark, size: 20),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------- Activity ring (concentric progress) ----------------
  Widget _buildActivityRing() {
    final stepProgress = (_todaySteps / stepGoal).clamp(0.0, 1.0);

    return Column(
      children: [
        Text('Daily Fitness Goal',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: Colors.white.withOpacity(0.85),
            )),
        if (!_pedometerAvailable)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Enable motion/activity permission to track steps',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 10,
                color: Colors.white.withOpacity(0.65),
              ),
            ),
          ),
        const SizedBox(height: 14),
        SizedBox(
          width: 170,
          height: 170,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer ring — steps
              SizedBox(
                width: 170,
                height: 170,
                child: CircularProgressIndicator(
                  value: stepProgress,
                  strokeWidth: 10,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.ringGreen),
                  strokeCap: StrokeCap.round,
                ),
              ),
              // Inner ring — calories (illustrative, fixed progress)
              SizedBox(
                width: 128,
                height: 128,
                child: CircularProgressIndicator(
                  value: 0.68,
                  strokeWidth: 10,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.ringOrange),
                  strokeCap: StrokeCap.round,
                ),
              ),
              // Center label
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.directions_walk_rounded,
                      color: Colors.white, size: 20),
                  const SizedBox(height: 4),
                  Text(
                    _todaySteps.toString(),
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'of $stepGoal steps',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const _MiniStat(
              icon: Icons.local_fire_department_rounded,
              value: '$caloriesBurned',
              unit: 'kcal',
              color: AppColors.ringOrange,
            ),
            _MiniStat(
              icon: Icons.map_rounded,
              value: distanceKm.toString(),
              unit: 'km',
              color: AppColors.ringBlue,
            ),
          ],
        ),
      ],
    );
  }

  // ---------------- AI chat quick card ----------------
  Widget _buildAIChatCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: VaidyaAppColors.meshGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.15), width: 1),
        boxShadow: [
          // Soft ambient shadow
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          // Colored "glow" — the premium touch that makes it feel alive
          BoxShadow(
            color: VaidyaAppColors.emerald.withOpacity(0.35),
            blurRadius: 26,
            spreadRadius: -8,
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ChatbotScreen()),
          );
        },
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 21),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ASK VAIDYA',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Colors.white,
                      )),
                  SizedBox(height: 2),
                  Text('Describe your symptoms for guidance',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        color: Colors.white70,
                      )),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
          ],
        ),
      ),
    );
  }

  // ---------------- Go Premium card ----------------
  Widget _buildPremiumCard(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pushNamed('/subscription'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFB020), Color(0xFFFF8A00)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8A00).withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.workspace_premium_rounded,
                  color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('GO PREMIUM',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Colors.white,
                      )),
                  SizedBox(height: 2),
                  Text('Unlimited chat, priority doctors, 20% off',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        color: Colors.white,
                      )),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
          ],
        ),
      ),
    );
  }

  // ---------------- Services grid ----------------
  Widget _buildServicesGrid(BuildContext context) {
    final services = [
      {
        'icon': Icons.medical_services_rounded,
        'label': 'Consult',
        'color': AppColors.indigoDark,
        'onTap': () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DoctorListScreen()),
            ),
      },
      {
        'icon': Icons.calendar_month_rounded,
        'label': 'Appointments',
        'color': AppColors.ringBlue,
        'onTap': () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DoctorListScreen()),
            ),
      },
      {
        'icon': Icons.description_rounded,
        'label': 'Reports',
        'color': AppColors.ringGreen,
        'onTap': () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DocumentScannerScreen()),
            ),
      },
      {
        'icon': Icons.medication_rounded,
        'label': 'Reminders',
        'color': AppColors.ringOrange,
        'onTap': () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const MedicineRemindersScreen()),
            ),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Services',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: services.map((s) {
            final color = s['color'] as Color;
            return GestureDetector(
              onTap: s['onTap'] as VoidCallback,
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(s['icon'] as IconData, color: color, size: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s['label'] as String,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.darkText,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------------- More tools (new advanced features) ----------------
  Widget _buildMoreToolsSection(BuildContext context) {
    final tools = [
      {
        'icon': Icons.mic_rounded,
        'label': 'AI Voice Assistant',
        'color': AppColors.indigoDark,
        'screen': const VoiceAssistantScreen(),
      },
      {
        'icon': Icons.receipt_long_rounded,
        'label': 'Prescription Reader',
        'color': AppColors.ringBlue,
        'screen': const PrescriptionReaderScreen(),
      },
      {
        'icon': Icons.water_drop_rounded,
        'label': 'Water Tracker',
        'color': AppColors.ringBlue,
        'screen': const WaterTrackerScreen(),
      },
      {
        'icon': Icons.health_and_safety_rounded,
        'label': '3D First-Aid',
        'color': AppColors.ringOrange,
        'screen': const FirstAidGuideScreen(),
      },
      {
        'icon': Icons.biotech_rounded,
        'label': 'AI Report Translator',
        'color': AppColors.ringGreen,
        'screen': const LabReportSimplifierScreen(),
      },
      {
        'icon': Icons.medication_liquid_rounded,
        'label': 'Smart Med Cabinet',
        'color': AppColors.ringBlue,
        'screen': const MedicineCabinetScreen(),
      },
      {
        'icon': Icons.qr_code_2_rounded,
        'label': 'Life Saver QR',
        'color': AppColors.danger,
        'screen': const EmergencyQrVaultScreen(),
      },
      {
        'icon': Icons.restaurant_menu_rounded,
        'label': 'AI Diet Planner',
        'color': AppColors.ringGreen,
        'screen': const DietPlannerScreen(),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('More tools',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 14),
        // Fixed height slightly taller than content (48 icon + 6 gap + 1
        // line of text ≈ 68) so a RenderFlex bottom overflow can't happen
        // even with slightly larger system font scaling.
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final tool = tools[index];
              final color = tool['color'] as Color;
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => tool['screen'] as Widget),
                  );
                },
                child: SizedBox(
                  width: 70,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(tool['icon'] as IconData, color: color, size: 22),
                      ),
                      const SizedBox(height: 6),
                      Flexible(
                        child: Text(
                          tool['label'] as String,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.darkText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ---------------- Doctors section ----------------
  Widget _buildDoctorsSection(BuildContext context) {
    final doctors = [
      {'name': 'Dr. Meera Shah', 'spec': 'Cardiologist', 'rating': '4.9'},
      {'name': 'Dr. Arjun Rao', 'spec': 'General care', 'rating': '4.8'},
      {'name': 'Dr. Leslie Alexander', 'spec': 'Neurology', 'rating': '4.7'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Popular doctors',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkText,
                )),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DoctorListScreen()),
                );
              },
              child: const Text('See all',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.indigoDark,
                  )),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...doctors.map((doc) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: AppColors.indigoGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        doc['name']!.split(' ').last[0],
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doc['name']!,
                            style: AppTextStyles.body
                                .copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(doc['spec']!, style: AppTextStyles.muted),
                      ],
                    ),
                  ),
                  GlowBadge(
                    label: doc['rating']!,
                    color: const Color(0xFFFFB020),
                    icon: Icons.star_rounded,
                  ),
                ],
              ),
            )),
      ],
    );
  }

  // ---------------- Floating bottom nav ----------------
  Widget _buildFloatingNav(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const _NavIcon(icon: Icons.home_rounded, label: 'Home', selected: true),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChatbotScreen()),
              );
            },
            child: const _NavIcon(icon: Icons.chat_bubble_rounded, label: 'Chat'),
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DoctorListScreen()),
              );
            },
            child: const _NavIcon(
                icon: Icons.medical_services_rounded, label: 'Doctors'),
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            child: const _NavIcon(icon: Icons.person_rounded, label: 'Profile'),
          ),
        ],
      ),
    );
  }
}

/// Small stat shown under the activity ring (calories / distance / heart rate)
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 6),
        Text('$value $unit',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            )),
      ],
    );
  }
}

/// Bottom nav icon used inside the floating pill nav bar
class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;

  const _NavIcon({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.indigoDark : AppColors.mutedText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 10,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: color,
          ),
        ),
      ],
    );
  }
}