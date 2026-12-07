import 'package:flutter/material.dart';

import 'sos_screen.dart';
import 'diet_planner_screen.dart';
import 'voice_assistant_screen.dart';
import 'first_aid_guide_screen.dart';
import 'lab_report_simplifier_screen.dart';
import 'medicine_cabinet_screen.dart';
import 'emergency_qr_vault_screen.dart';
import '../services/pdf_export_service.dart';

const Color kDeepTeal = Color(0xFF004D40);
const Color kEmeraldGreen = Color(0xFF10B981);

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: kDeepTeal,
        foregroundColor: Colors.white,
        title: const Text(
          'Vaidya',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: kDeepTeal,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Here\'s your health overview for today.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),

            // ---- Emergency SOS ----
            const SosQuickButton(),
            const SizedBox(height: 20),

            // ---- More Tools Section ----
            _buildMoreToolsSection(context),
            const SizedBox(height: 20),

            // ---- Quick Actions Grid ----
            Row(
              children: [
                Expanded(
                  child: _DashboardActionCard(
                    icon: Icons.restaurant_menu_rounded,
                    title: 'Diet Planner',
                    subtitle: 'AI meal plan',
                    color: kEmeraldGreen,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DietPlannerScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardActionCard(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'Export Report',
                    subtitle: 'PDF summary',
                    color: kDeepTeal,
                    onTap: () => _exportHealthSummary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---- Full-Width Export Button ----
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kDeepTeal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text(
                  'Export PDF Report',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () => _exportHealthSummary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Horizontal Tools Selector Widget ----
  Widget _buildMoreToolsSection(BuildContext context) {
    final List<Map<String, dynamic>> tools = [
      {
        'icon': Icons.mic_rounded,
        'label': 'AI Voice',
        'color': kDeepTeal,
        'screen': const VoiceAssistantScreen(),
      },
      {
        'icon': Icons.health_and_safety_rounded,
        'label': 'First-Aid',
        'color': Colors.orange,
        'screen': const FirstAidGuideScreen(),
      },
      {
        'icon': Icons.biotech_rounded,
        'label': 'Report AI',
        'color': kEmeraldGreen,
        'screen': const LabReportSimplifierScreen(),
      },
      {
        'icon': Icons.medication_liquid_rounded,
        'label': 'Med Cabinet',
        'color': Colors.blue,
        'screen': const MedicineCabinetScreen(),
      },
      {
        'icon': Icons.qr_code_2_rounded,
        'label': 'Life QR',
        'color': Colors.red,
        'screen': const EmergencyQrVaultScreen(),
      },
      {
        'icon': Icons.restaurant_menu_rounded,
        'label': 'Diet Planner',
        'color': kEmeraldGreen,
        'screen': const DietPlannerScreen(),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'More Tools',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: kDeepTeal,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tools.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final tool = tools[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => tool['screen'] as Widget,
                    ),
                  );
                },
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: (tool['color'] as Color).withOpacity(0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: (tool['color'] as Color).withOpacity(0.3),
                        ),
                      ),
                      child: Icon(
                        tool['icon'] as IconData,
                        color: tool['color'] as Color,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tool['label'] as String,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263238),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _exportHealthSummary(BuildContext context) async {
    await PdfExportService.exportHealthSummary(
      context: context,
      patient: const PatientProfile(
        name: 'Tanya',
        age: '21',
        bloodGroup: 'O+',
      ),
      steps: const StepData(
        todaySteps: 6540,
        weeklyAverage: 5800,
        distanceKm: 4.2,
        caloriesBurned: 310,
      ),
      vitals: const [
        VitalReading(label: 'Heart Rate', value: '76', unit: 'bpm'),
        VitalReading(label: 'SpO2', value: '98', unit: '%'),
        VitalReading(label: 'Blood Pressure', value: '118/78', unit: 'mmHg'),
      ],
      emergencyContact: const EmergencyContact(
        name: 'Rohan Sharma',
        relation: 'Brother',
        phone: '+91 98765 43210',
      ),
      onSuccess: () {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Report shared successfully')),
          );
        }
      },
    );
  }
}

class _DashboardActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _DashboardActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF263238),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}