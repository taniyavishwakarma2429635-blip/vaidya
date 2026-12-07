import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../services/gemini_service.dart';

/// Prescription Reader: scan a (handwritten) doctor's prescription and get
/// a clear, simple explanation of what is written. Uses Gemini vision.
///
/// It only EXPLAINS what the doctor wrote. It never suggests medicines.
class PrescriptionReaderScreen extends StatefulWidget {
  const PrescriptionReaderScreen({super.key});

  @override
  State<PrescriptionReaderScreen> createState() =>
      _PrescriptionReaderScreenState();
}

class _PrescriptionReaderScreenState extends State<PrescriptionReaderScreen> {
  final FlutterTts _tts = FlutterTts();

  bool _hindi = false; // language of the explanation
  bool _loading = false;
  bool _speaking = false;
  String? _error;
  File? _image;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _tts.setSpeechRate(0.5);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _speaking = false);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  // ── Scan ──────────────────────────────────────────────────────────────
  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final picked = await ImagePicker()
          .pickImage(source: source, imageQuality: 90, maxWidth: 2000);
      if (picked == null) return;

      await _tts.stop();
      setState(() {
        _image = File(picked.path);
        _loading = true;
        _error = null;
        _result = null;
        _speaking = false;
      });

      final result = await GeminiService.analyzePrescription(
        _image!,
        hindi: _hindi,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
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

  // ── Read aloud ────────────────────────────────────────────────────────
  String _summaryText() {
    final r = _result;
    if (r == null) return '';
    final meds = (r['medicines'] is List) ? r['medicines'] as List : const [];
    final b = StringBuffer();
    var i = 1;
    for (final raw in meds) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      b.write(_hindi ? 'दवा $i. ' : 'Medicine $i. ');
      b.write('${m['name'] ?? ''} ${m['dose'] ?? ''}. ');
      if ('${m['timing'] ?? ''}'.isNotEmpty) b.write('${m['timing']}. ');
      if ('${m['duration'] ?? ''}'.isNotEmpty) b.write('${m['duration']}. ');
      if ('${m['instructions'] ?? ''}'.isNotEmpty) {
        b.write('${m['instructions']}. ');
      }
      i++;
    }
    final advice = '${r['other_advice'] ?? ''}';
    if (advice.isNotEmpty) b.write(advice);
    return b.toString().replaceAll(RegExp(r'[*#_`>]'), ' ');
  }

  Future<void> _toggleSpeak() async {
    if (_speaking) {
      await _tts.stop();
      setState(() => _speaking = false);
      return;
    }
    final text = _summaryText();
    if (text.trim().isEmpty) return;
    await _tts.setLanguage(_hindi ? 'hi-IN' : 'en-IN');
    setState(() => _speaking = true);
    await _tts.speak(text);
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLanguageToggle(),
                    const SizedBox(height: 14),
                    _buildScanButton(),
                    if (_error != null) _buildError(),
                    if (_image != null) _buildImagePreview(),
                    if (_loading) _buildLoading(),
                    if (_result != null && !_loading) ..._buildResult(),
                    if (_result == null && !_loading && _image == null)
                      _buildEmptyHint(),
                    const SizedBox(height: 16),
                    Text(
                      _hindi
                          ? 'यह सिर्फ़ समझाने के लिए है। दवा लेने से पहले अपने डॉक्टर या दवा की दुकान वाले से ज़रूर पूछें। AI से गलती हो सकती है।'
                          : 'This only explains what is written. Always confirm with your doctor or pharmacist before taking any medicine. AI can make mistakes.',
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
          Text('Prescription Reader',
              style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildLanguageToggle() {
    return Row(
      children: [
        Text(_hindi ? 'समझाने की भाषा:' : 'Explain in:',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(width: 10),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('English')),
            ButtonSegment(value: true, label: Text('हिन्दी')),
          ],
          selected: {_hindi},
          onSelectionChanged:
              _loading ? null : (s) => setState(() => _hindi = s.first),
        ),
      ],
    );
  }

  Widget _buildScanButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _loading ? null : _showSourceSheet,
        icon: const Icon(Icons.document_scanner),
        label: Text(_hindi ? 'पर्ची स्कैन करें' : 'Scan prescription'),
        style: ElevatedButton.styleFrom(
          backgroundColor: VaidyaAppColors.deepTeal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _buildEmptyHint() {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Text(
          _hindi
              ? 'डॉक्टर की पर्ची की साफ़ फोटो लीजिए।\nहम बताएँगे कि उसमें क्या लिखा है,\nकौन सी दवा कब और कितने दिन लेनी है।'
              : 'Take a clear photo of the doctor\'s prescription.\nWe will tell you what is written:\nwhich medicine, when, and for how many days.',
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.black54, fontSize: 14, height: 1.6),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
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

  Widget _buildImagePreview() {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(_image!, height: 160, width: double.infinity, fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: Center(
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              _hindi ? 'पर्ची पढ़ रहे हैं...' : 'Reading the prescription...',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  // ── Result ────────────────────────────────────────────────────────────
  List<Widget> _buildResult() {
    final r = _result!;
    final meds = (r['medicines'] is List) ? r['medicines'] as List : const [];
    final doctor = '${r['doctor_name'] ?? ''}'.trim();
    final date = '${r['date'] ?? ''}'.trim();
    final advice = '${r['other_advice'] ?? ''}'.trim();
    final unreadable = '${r['unreadable_parts'] ?? ''}'.trim();

    return [
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: Text(
              _hindi ? 'पर्ची में लिखा है' : 'What is written',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          OutlinedButton.icon(
            onPressed: _toggleSpeak,
            icon: Icon(_speaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                size: 18),
            label: Text(_speaking
                ? (_hindi ? 'रोकें' : 'Stop')
                : (_hindi ? 'सुनें' : 'Listen')),
          ),
        ],
      ),
      if (doctor.isNotEmpty || date.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(
          [if (doctor.isNotEmpty) doctor, if (date.isNotEmpty) date].join('  •  '),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      const SizedBox(height: 12),
      if (meds.isEmpty)
        Text(_hindi ? 'कोई दवा नहीं मिली।' : 'No medicines found.',
            style: Theme.of(context).textTheme.bodyMedium),
      ...meds.whereType<Map>().map((m) => _medicineCard(Map<String, dynamic>.from(m))),
      if (advice.isNotEmpty) ...[
        const SizedBox(height: 4),
        _infoBox(
          icon: Icons.tips_and_updates_outlined,
          title: _hindi ? 'डॉक्टर की और सलाह' : 'Other advice from the doctor',
          text: advice,
          color: VaidyaAppColors.deepTeal,
        ),
      ],
      if (unreadable.isNotEmpty) ...[
        const SizedBox(height: 12),
        _infoBox(
          icon: Icons.visibility_off_outlined,
          title: _hindi ? 'जो पढ़ नहीं पाए' : 'Could not read',
          text: unreadable,
          color: const Color(0xFFE8A93A),
        ),
      ],
    ];
  }

  Widget _medicineCard(Map<String, dynamic> m) {
    final name = '${m['name'] ?? ''}'.trim();
    final dose = '${m['dose'] ?? ''}'.trim();
    final timing = '${m['timing'] ?? ''}'.trim();
    final duration = '${m['duration'] ?? ''}'.trim();
    final instructions = '${m['instructions'] ?? ''}'.trim();
    final unclear = m['unclear'] == true;
    final accent =
        unclear ? const Color(0xFFE8A93A) : VaidyaAppColors.emerald;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VaidyaAppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.medication_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  dose.isEmpty ? name : '$name  •  $dose',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (unclear) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _hindi
                    ? 'लिखावट साफ़ नहीं है, दुकान वाले से पक्का कर लें'
                    : 'Handwriting unclear, please confirm with the pharmacist',
                style: TextStyle(
                    fontSize: 10.5, fontWeight: FontWeight.w700, color: accent),
              ),
            ),
          ],
          if (timing.isNotEmpty)
            _detailRow(Icons.schedule_rounded, _hindi ? 'कब लें' : 'When', timing),
          if (duration.isNotEmpty)
            _detailRow(Icons.event_rounded, _hindi ? 'कितने दिन' : 'For', duration),
          if (instructions.isNotEmpty)
            _detailRow(Icons.info_outline_rounded,
                _hindi ? 'ध्यान दें' : 'Note', instructions),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: VaidyaAppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.bodySmall,
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBox({
    required IconData icon,
    required String title,
    required String text,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}