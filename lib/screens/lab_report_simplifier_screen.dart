import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../widgets/glass_card.dart';
// TODO: adjust this path to wherever gemini_service.dart lives in your project
import '../services/gemini_service.dart';

class _LabValue {
  final String name;
  final String rawText;
  final double percentOfRange;
  final String plainExplanation;
  final Color statusColor;
  final String statusLabel;

  const _LabValue({
    required this.name,
    required this.rawText,
    required this.percentOfRange,
    required this.plainExplanation,
    required this.statusColor,
    required this.statusLabel,
  });

  /// Builds a value from the JSON map returned by GeminiService.analyzeLabReport
  factory _LabValue.fromMap(Map<String, dynamic> m) {
    final status = (m['status'] ?? 'normal').toString().toLowerCase();
    Color color;
    String label;
    switch (status) {
      case 'high':
        color = VaidyaAppColors.error;
        label = 'Above normal';
        break;
      case 'low':
        color = const Color(0xFFE8A93A);
        label = 'Below normal';
        break;
      case 'borderline':
        color = const Color(0xFFE8A93A);
        label = 'Borderline';
        break;
      default:
        color = VaidyaAppColors.emerald;
        label = 'Within range';
    }
    final p = (m['percent'] is num) ? (m['percent'] as num).toDouble() : 0.5;
    return _LabValue(
      name: (m['name'] ?? 'Test').toString(),
      rawText: (m['raw_text'] ?? '').toString(),
      percentOfRange: p.clamp(0.05, 1.0),
      plainExplanation: (m['explanation'] ?? '').toString(),
      statusColor: color,
      statusLabel: label,
    );
  }
}

class LabReportSimplifierScreen extends StatefulWidget {
  const LabReportSimplifierScreen({super.key});

  @override
  State<LabReportSimplifierScreen> createState() =>
      _LabReportSimplifierScreenState();
}

class _LabReportSimplifierScreenState extends State<LabReportSimplifierScreen> {
  bool _showSimplified = true;
  bool _loading = false;
  bool _isScanned = false; // false = showing sample data
  String? _error;

  // Sample data shown until the user scans a real report.
  static const List<_LabValue> _sampleValues = [
    _LabValue(
      name: 'HbA1c (Blood Sugar, 3-month avg)',
      rawText: 'HbA1c 7.5 % (Ref: 4.0–5.6 %)',
      percentOfRange: 0.78,
      statusColor: VaidyaAppColors.error,
      statusLabel: 'Above normal',
      plainExplanation:
          'This measures your average blood sugar over the last 3 months. '
          '7.5% is higher than the healthy range — worth discussing with a doctor.',
    ),
    _LabValue(
      name: 'Total Cholesterol',
      rawText: 'Cholesterol 195 mg/dL (Ref: <200 mg/dL)',
      percentOfRange: 0.55,
      statusColor: VaidyaAppColors.emerald,
      statusLabel: 'Within range',
      plainExplanation:
          'Your cholesterol level is within the healthy range. Keep up '
          'balanced eating and regular activity to maintain it.',
    ),
    _LabValue(
      name: 'Hemoglobin',
      rawText: 'Hb 11.2 g/dL (Ref: 12.0–15.5 g/dL)',
      percentOfRange: 0.35,
      statusColor: Color(0xFFE8A93A),
      statusLabel: 'Slightly low',
      plainExplanation:
          'Hemoglobin carries oxygen in your blood. Yours is a little below '
          'the typical range, which can cause tiredness — mention this at '
          'your next check-up.',
    ),
  ];

  List<_LabValue> _values = _sampleValues;

  // ── Scanning ──────────────────────────────────────────────────────────
  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final picked =
          await ImagePicker().pickImage(source: source, imageQuality: 85);
      if (picked == null) return;

      setState(() {
        _loading = true;
        _error = null;
      });

      final result = await GeminiService.analyzeLabReport(File(picked.path));
      if (!mounted) return;
      setState(() {
        _values = result.map(_LabValue.fromMap).toList();
        _isScanned = true;
        _showSimplified = true;
        _loading = false;
      });
    } on GeminiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _loading = false;
      });
    }
  }

  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndScan(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickAndScan(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildScanButton(context),
            if (_error != null) _buildError(),
            _buildToggle(context),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        children: [
                          if (!_isScanned)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Showing sample data. Tap "Scan lab report" to use your own.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ..._values.map((v) => Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _showSimplified
                                    ? _buildSimplifiedCard(context, v)
                                    : _buildRawCard(context, v),
                              )),
                          Text(
                            'This is general information, not medical advice. '
                            'Please consult a doctor to understand your results.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _loading ? null : _showSourceSheet,
          icon: const Icon(Icons.document_scanner),
          label: const Text('Scan lab report'),
          style: ElevatedButton.styleFrom(
            backgroundColor: VaidyaAppColors.deepTeal,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: VaidyaAppColors.error.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(_error!,
            style: const TextStyle(color: VaidyaAppColors.error, fontSize: 13)),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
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
                  BoxShadow(
                      color: VaidyaAppColors.deepTeal.withOpacity(0.08),
                      blurRadius: 8),
                ],
              ),
              child: const Icon(Icons.arrow_back,
                  color: VaidyaAppColors.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text('Lab Report Simplifier',
              style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildToggle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: VaidyaAppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: _toggleButton(context, 'Simplified', _showSimplified,
                  () => setState(() => _showSimplified = true)),
            ),
            Expanded(
              child: _toggleButton(context, 'Raw report', !_showSimplified,
                  () => setState(() => _showSimplified = false)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleButton(
      BuildContext context, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? VaidyaAppColors.deepTeal : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: selected ? Colors.white : VaidyaAppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSimplifiedCard(BuildContext context, _LabValue value) {
    return GlassCard(
      tint: VaidyaAppColors.surfaceWhite,
      tintOpacity: 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircularPercentIndicator(
                radius: 34,
                lineWidth: 8,
                percent: value.percentOfRange,
                animation: true,
                animationDuration: 800,
                circularStrokeCap: CircularStrokeCap.round,
                backgroundColor: value.statusColor.withOpacity(0.12),
                progressColor: value.statusColor,
                center: Icon(
                  value.statusColor == VaidyaAppColors.emerald
                      ? Icons.check_rounded
                      : Icons.priority_high_rounded,
                  color: value.statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value.name,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: value.statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        value.statusLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: value.statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value.plainExplanation,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _buildRawCard(BuildContext context, _LabValue value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF004D40).withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 90),
                child: Text(
                  value.name,
                  style: const TextStyle(
                    color: Color(0xFF6B7C7E),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value.rawText,
                style: const TextStyle(
                  color: Color(0xFF1F2937),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: value.statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: value.statusColor.withOpacity(0.3)),
              ),
              child: Text(
                value.statusLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: value.statusColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}