import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'diet_planner_screen.dart';
import 'document_scanner_screen.dart';
import 'lab_report_simplifier_screen.dart';
import 'medicine_cabinet_screen.dart';

/// Health Dashboard — a single-screen overview of the user's vitals,
/// quick health tools, and access to the AI Diet Planner.
class HealthDashboardScreen extends StatelessWidget {
  const HealthDashboardScreen({super.key});

  // TODO: replace with real values from backend / sensors / storage.
  static const int heartRateBpm = 76;
  static const int spo2Percent = 98;
  static const String bloodPressure = '118/78';
  static const double weightKg = 64.5;
  static const double bmi = 22.4;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.indigoDark,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.indigoGradient),
          ),
          SafeArea(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Health Dashboard',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Your vitals at a glance',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.85),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FC),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildVitalsGrid(),
                          const SizedBox(height: 26),
                          _buildDietPlannerCard(context),
                          const SizedBox(height: 26),
                          _buildToolsSection(context),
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
    );
  }

  // ---------------- Vitals grid ----------------
  Widget _buildVitalsGrid() {
    final vitals = [
      {
        'icon': Icons.favorite_rounded,
        'label': 'Heart Rate',
        'value': '$heartRateBpm',
        'unit': 'bpm',
        'color': const Color(0xFFFF7A93),
      },
      {
        'icon': Icons.bloodtype_rounded,
        'label': 'SpO2',
        'value': '$spo2Percent',
        'unit': '%',
        'color': AppColors.ringBlue,
      },
      {
        'icon': Icons.monitor_heart_rounded,
        'label': 'Blood Pressure',
        'value': bloodPressure,
        'unit': 'mmHg',
        'color': AppColors.danger,
      },
      {
        'icon': Icons.monitor_weight_rounded,
        'label': 'Weight',
        'value': weightKg.toString(),
        'unit': 'kg',
        'color': AppColors.ringGreen,
      },
      {
        'icon': Icons.speed_rounded,
        'label': 'BMI',
        'value': bmi.toString(),
        'unit': '',
        'color': AppColors.ringOrange,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vitals',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: vitals.map((v) {
            final color = v['color'] as Color;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(v['icon'] as IconData, color: color, size: 18),
                  ),
                  const Spacer(),
                  Text(
                    '${v['value']} ${v['unit']}',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    v['label'] as String,
                    style: AppTextStyles.muted,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------------- Diet planner highlight card ----------------
  Widget _buildDietPlannerCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.ringGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.ringGreen.withOpacity(0.3)),
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const DietPlannerScreen()),
          );
        },
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.ringGreen.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: AppColors.ringGreen,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Diet Planner',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Get a personalized meal plan based on your goals',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11.5,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: AppColors.ringGreen, size: 14),
          ],
        ),
      ),
    );
  }

  // ---------------- Other health tools ----------------
  Widget _buildToolsSection(BuildContext context) {
    final tools = [
      {
        'icon': Icons.description_rounded,
        'label': 'Reports',
        'color': AppColors.ringGreen,
        'screen': const DocumentScannerScreen(),
      },
      {
        'icon': Icons.biotech_rounded,
        'label': 'Lab Report AI',
        'color': AppColors.ringBlue,
        'screen': const LabReportSimplifierScreen(),
      },
      {
        'icon': Icons.medication_liquid_rounded,
        'label': 'Med Cabinet',
        'color': AppColors.indigoDark,
        'screen': const MedicineCabinetScreen(),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Health tools',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.darkText,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: tools.map((t) {
            final color = t['color'] as Color;
            return GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => t['screen'] as Widget),
                );
              },
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(t['icon'] as IconData, color: color, size: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t['label'] as String,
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
}