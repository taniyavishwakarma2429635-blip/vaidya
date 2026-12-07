import 'package:flutter/material.dart';
import 'package:vaidya/theme/app_theme.dart';

enum RiskLevel { low, moderate, urgent }

class _RiskCategory {
  final String title;
  final String detail;
  final RiskLevel level;

  const _RiskCategory({required this.title, required this.detail, required this.level});
}

/// ─────────────────────────────────────────────────────────────────────────
/// SCREEN 9: RISK ASSESSMENT RESULT
/// Shows the outcome of a scanned report / symptom check as color-coded
/// risk badges — Green (low risk), Yellow (moderate), Red (urgent).
/// ─────────────────────────────────────────────────────────────────────────
class RiskAssessmentScreen extends StatelessWidget {
  const RiskAssessmentScreen({super.key});

  // TODO: replace with a real assessment result from your backend/AI model.
  static const List<_RiskCategory> _results = [
    _RiskCategory(
      title: 'Overall health',
      detail: 'Vitals and recent activity are within a healthy range.',
      level: RiskLevel.low,
    ),
    _RiskCategory(
      title: 'Cholesterol levels',
      detail: 'Slightly above the ideal range — worth monitoring.',
      level: RiskLevel.moderate,
    ),
    _RiskCategory(
      title: 'Blood pressure',
      detail: 'Readings suggest urgent follow-up with a doctor.',
      level: RiskLevel.urgent,
    ),
  ];

  Color _colorFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.low:
        return VaidyaAppColors.emerald;
      case RiskLevel.moderate:
        return const Color(0xFFE8A93A);
      case RiskLevel.urgent:
        return VaidyaAppColors.error;
    }
  }

  String _labelFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.low:
        return 'Low risk';
      case RiskLevel.moderate:
        return 'Moderate — attention needed';
      case RiskLevel.urgent:
        return 'Urgent care needed';
    }
  }

  IconData _iconFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.low:
        return Icons.check_circle_rounded;
      case RiskLevel.moderate:
        return Icons.warning_rounded;
      case RiskLevel.urgent:
        return Icons.error_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Overall assessment = worst individual result, a common and safe
    // approach for a health-risk summary (never understate risk).
    final overallLevel = _results.any((r) => r.level == RiskLevel.urgent)
        ? RiskLevel.urgent
        : _results.any((r) => r.level == RiskLevel.moderate)
            ? RiskLevel.moderate
            : RiskLevel.low;

    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildOverallCard(context, overallLevel),
              const SizedBox(height: 24),
              Text('Detailed breakdown', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ..._results.map((r) => _buildRiskTile(context, r)),
              const SizedBox(height: 24),
              if (overallLevel != RiskLevel.low) _buildConsultButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: VaidyaAppColors.surfaceWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: VaidyaAppColors.deepTeal.withOpacity(0.08), blurRadius: 8),
              ],
            ),
            child: const Icon(Icons.arrow_back, color: VaidyaAppColors.textPrimary, size: 16),
          ),
        ),
        const SizedBox(width: 14),
        Text('Risk Assessment', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }

  Widget _buildOverallCard(BuildContext context, RiskLevel overall) {
    final color = _colorFor(overall);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(_iconFor(overall), color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Overall result', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    _labelFor(overall),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskTile(BuildContext context, _RiskCategory category) {
    final color = _colorFor(category.level);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_iconFor(category.level), color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(category.title,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600)),
                      ),
                      // Pill-shaped status badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _labelFor(category.level).split(' —').first,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(category.detail, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsultButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          // TODO: navigate to DoctorListScreen, ideally pre-filtered by relevant specialization
        },
        icon: const Icon(Icons.medical_services_rounded, size: 18),
        label: const Text('Consult a doctor now'),
      ),
    );
  }
}