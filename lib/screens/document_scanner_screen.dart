import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../services/gemini_service.dart';
import '../widgets/live_camera_preview.dart';
import 'risk_assessment_screen.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// DOCUMENT SCANNER — real live camera + real AI reading
/// "Scan & Assess" takes a photo, sends it to Gemini
/// (GeminiService.analyzeLabReport), and shows the result in simple
/// language in a bottom sheet. From there the user can open the
/// Risk Assessment screen.
///
/// No OCR package is needed: Gemini reads the image directly.
/// Needs internet + a valid key in lib/services/api_keys.dart.
/// ─────────────────────────────────────────────────────────────────────────
class DocumentScannerScreen extends StatefulWidget {
  const DocumentScannerScreen({super.key});

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beamController;
  CameraController? _cameraController;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _beamController.dispose();
    super.dispose();
  }

  Future<void> _handleScanComplete() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _isProcessing) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // 1. Take a real photo.
      final XFile photo = await controller.takePicture();

      // 2. Let Gemini read the report.
      final results = await GeminiService.analyzeLabReport(File(photo.path));

      if (!mounted) return;
      setState(() => _isProcessing = false);

      // 3. Show the simplified result.
      final action = await _showResultsSheet(results);

      if (!mounted) return;
      if (action == 'risk') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const RiskAssessmentScreen()),
        );
      }
    } on GeminiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not scan the report. Please try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _isProcessing = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ── Result sheet ──────────────────────────────────────────────────────
  Future<String?> _showResultsSheet(List<Map<String, dynamic>> results) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const Text(
                  'Your report, in simple words',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF004D40),
                  ),
                ),
                const SizedBox(height: 14),
                ...results.map(_buildResultCard),
                const SizedBox(height: 4),
                const Text(
                  'This is general information, not medical advice. '
                  'Please consult a doctor to understand your results.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop('again'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Color(0xFF004D40)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Scan another',
                            style: TextStyle(color: Color(0xFF004D40))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop('risk'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF004D40),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Risk assessment'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'normal').toString().toLowerCase();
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

    final name = (item['name'] ?? 'Test').toString();
    final rawText = (item['raw_text'] ?? '').toString();
    final explanation = (item['explanation'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (rawText.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              rawText,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
                fontFamily: 'monospace',
              ),
            ),
          ],
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              explanation,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  // ── Scanner UI ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10181A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(child: _buildScannerViewport(context)),
            _buildBottomAction(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          const Text(
            'Scan Medical Report',
            style: TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerViewport(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Stack(
            children: [
              // Real live camera feed
              Positioned.fill(
                child: LiveCameraPreview(
                  borderRadius: 12,
                  onControllerReady: (controller) {
                    setState(() => _cameraController = controller);
                  },
                  overlay: Stack(
                    children: [
                      const _ScannerFrame(),
                      AnimatedBuilder(
                        animation: _beamController,
                        builder: (context, child) {
                          return Align(
                            alignment:
                                Alignment(0, -1 + 2 * _beamController.value),
                            child: Container(
                              height: 2,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 30),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    VaidyaAppColors.cyanAccent.withOpacity(0),
                                    VaidyaAppColors.cyanAccent,
                                    VaidyaAppColors.cyanAccent.withOpacity(0),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                      color: VaidyaAppColors.cyanAccent
                                          .withOpacity(0.8),
                                      blurRadius: 8),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              if (_isProcessing)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                              color: VaidyaAppColors.cyanAccent),
                          SizedBox(height: 14),
                          Text('Reading your report...',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(
        children: [
          const Text(
            'Align the report within the frame',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _handleScanComplete,
              style: ElevatedButton.styleFrom(
                backgroundColor: VaidyaAppColors.cyanAccent,
                foregroundColor: const Color(0xFF10181A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Scan & Assess',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws four glowing cyan corner brackets around the scan viewport.
class _ScannerFrame extends StatelessWidget {
  const _ScannerFrame();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(top: 0, left: 0, child: _CornerBracket(rotation: 0)),
        Positioned(top: 0, right: 0, child: _CornerBracket(rotation: 1)),
        Positioned(bottom: 0, left: 0, child: _CornerBracket(rotation: 3)),
        Positioned(bottom: 0, right: 0, child: _CornerBracket(rotation: 2)),
      ],
    );
  }
}

class _CornerBracket extends StatelessWidget {
  final int rotation;

  const _CornerBracket({required this.rotation});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation * 1.5708,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: const Border(
            top: BorderSide(color: VaidyaAppColors.cyanAccent, width: 3),
            left: BorderSide(color: VaidyaAppColors.cyanAccent, width: 3),
          ),
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(8)),
          boxShadow: [
            BoxShadow(
                color: VaidyaAppColors.cyanAccent.withOpacity(0.6),
                blurRadius: 8)
          ],
        ),
      ),
    );
  }
}