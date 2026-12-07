import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../services/gemini_service.dart';
import '../widgets/live_camera_preview.dart';

enum ExpiryStatus { safe, expiringSoon, expired }

class _Medicine {
  final String id;
  final String name;
  final String dosage;
  final DateTime expiryDate;

  const _Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.expiryDate,
  });

  /// Days left counted on calendar dates (a medicine is valid through its
  /// printed expiry date). Negative = already expired.
  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  ExpiryStatus get status {
    final d = daysLeft;
    if (d < 0) return ExpiryStatus.expired;
    if (d <= 30) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.safe;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'expiry': expiryDate.toIso8601String(),
      };

  factory _Medicine.fromJson(Map<String, dynamic> json) => _Medicine(
        id: json['id'].toString(),
        name: json['name'].toString(),
        dosage: json['dosage'].toString(),
        expiryDate: DateTime.parse(json['expiry'].toString()),
      );
}

/// What Gemini read from a photo of a medicine pack.
class _ScanResult {
  final String name;
  final String dosage;
  final DateTime? expiry;

  const _ScanResult({
    required this.name,
    required this.dosage,
    required this.expiry,
  });
}

const String _stripPrompt = '''
This is a photo of a medicine strip, bottle or box. Read what is printed on it.
Return ONLY one JSON object. No markdown, no code fences, no extra text.
Keys:
- "is_medicine": true or false (false if the image is not a medicine pack)
- "name": medicine name exactly as printed, "" if not readable
- "strength": strength as printed, e.g. "500 mg", "" if not visible
- "expiry_date": the EXPIRY / EXP date printed on the pack, formatted as
  "YYYY-MM-DD", or "YYYY-MM" if only month and year are printed.
  "" if you cannot clearly see an expiry date.
  Do NOT use the manufacturing (MFG) date.
STRICT RULES:
- Only report what is actually printed. NEVER guess a name or a date.
- If you are unsure about any value, return "" for it.
If the image is not a medicine pack, return {"is_medicine": false}.
''';

DateTime? _parseExpiry(String text) {
  final t = text.trim();
  final full = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(t);
  if (full != null) {
    final y = int.parse(full.group(1)!);
    final m = int.parse(full.group(2)!);
    final d = int.parse(full.group(3)!);
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }
  final ym = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(t);
  if (ym != null) {
    final y = int.parse(ym.group(1)!);
    final m = int.parse(ym.group(2)!);
    if (m < 1 || m > 12) return null;
    // Month + year only: medicine is valid until the last day of that month.
    return DateTime(y, m + 1, 0);
  }
  return null;
}

_ScanResult _parseScan(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();
  dynamic decoded;
  try {
    decoded = jsonDecode(cleaned);
  } catch (_) {
    throw GeminiException(
        'Couldn\'t read the strip. Please try a clearer photo.');
  }
  if (decoded is! Map || decoded['is_medicine'] != true) {
    throw GeminiException(
        'This doesn\'t look like a medicine pack. Please try again.');
  }
  final strength = (decoded['strength'] ?? '').toString().trim();
  return _ScanResult(
    name: (decoded['name'] ?? '').toString().trim(),
    dosage: strength.isEmpty ? 'As directed' : strength,
    expiry: _parseExpiry((decoded['expiry_date'] ?? '').toString()),
  );
}

String _formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// ─────────────────────────────────────────────────────────────────────────
/// SMART MEDICINE CABINET & EXPIRY TRACKER
///  • "Scan Strip": photo is read by Gemini (name + expiry date). The user
///    always confirms/edits the details before saving.
///  • "+" button: add a medicine manually.
///  • Swipe a medicine left to delete it.
///  • The list is saved on the phone (shared_preferences).
/// ─────────────────────────────────────────────────────────────────────────
class MedicineCabinetScreen extends StatefulWidget {
  const MedicineCabinetScreen({super.key});

  @override
  State<MedicineCabinetScreen> createState() => _MedicineCabinetScreenState();
}

class _MedicineCabinetScreenState extends State<MedicineCabinetScreen> {
  static const String _prefsKey = 'medicine_cabinet_v1';

  List<_Medicine> _medicines = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// First launch only: a few sample items so the screen is not empty.
  /// They can be deleted by swiping.
  List<_Medicine> _sampleMedicines() {
    final now = DateTime.now();
    return [
      _Medicine(
        id: 'seed_1',
        name: 'Vitamin D3',
        dosage: '1 tablet, daily',
        expiryDate: now.add(const Duration(days: 240)),
      ),
      _Medicine(
        id: 'seed_2',
        name: 'Cetirizine',
        dosage: '1 tablet, as needed',
        expiryDate: now.add(const Duration(days: 18)),
      ),
      _Medicine(
        id: 'seed_3',
        name: 'Amoxicillin',
        dosage: '2 capsules, twice daily',
        expiryDate: now.subtract(const Duration(days: 5)),
      ),
      _Medicine(
        id: 'seed_4',
        name: 'Multivitamin',
        dosage: '1 tablet, daily',
        expiryDate: now.add(const Duration(days: 120)),
      ),
    ];
  }

  Future<void> _load() async {
    List<_Medicine> list;
    var needsSave = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) {
        list = _sampleMedicines();
        needsSave = true;
      } else {
        final decoded = jsonDecode(raw) as List<dynamic>;
        list = decoded
            .map((e) => _Medicine.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {
      list = _sampleMedicines();
      needsSave = true;
    }
    if (!mounted) return;
    setState(() {
      _medicines = list;
      _loaded = true;
    });
    if (needsSave) await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(_medicines.map((m) => m.toJson()).toList()),
      );
    } catch (_) {
      // Saving is best-effort; the list still works for this session.
    }
  }

  Color _colorFor(ExpiryStatus status) {
    switch (status) {
      case ExpiryStatus.safe:
        return VaidyaAppColors.emerald;
      case ExpiryStatus.expiringSoon:
        return const Color(0xFFE8A93A);
      case ExpiryStatus.expired:
        return VaidyaAppColors.error;
    }
  }

  String _labelFor(ExpiryStatus status) {
    switch (status) {
      case ExpiryStatus.safe:
        return 'Safe';
      case ExpiryStatus.expiringSoon:
        return 'Expiring soon';
      case ExpiryStatus.expired:
        return 'Expired';
    }
  }

  // ── Add / confirm dialog ──────────────────────────────────────────────
  Future<void> _showEditDialog({
    String name = '',
    String dosage = '',
    DateTime? expiry,
    String? note,
  }) async {
    final nameCtrl = TextEditingController(text: name);
    final doseCtrl = TextEditingController(text: dosage);
    DateTime? date = expiry;

    final result = await showDialog<_Medicine>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final canSave = nameCtrl.text.trim().isNotEmpty && date != null;
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Confirm medicine',
              style: TextStyle(
                  color: VaidyaAppColors.deepTeal, fontWeight: FontWeight.w700),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (note != null) ...[
                    Text(note,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setLocal(() {}),
                    decoration:
                        const InputDecoration(labelText: 'Medicine name'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: doseCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Strength / dosage (optional)'),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event, size: 18),
                      label: Text(date == null
                          ? 'Pick expiry date'
                          : 'Expiry: ${_formatDate(date!)}'),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocal(() => date = picked);
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: canSave
                    ? () => Navigator.of(ctx).pop(
                          _Medicine(
                            id: DateTime.now()
                                .microsecondsSinceEpoch
                                .toString(),
                            name: nameCtrl.text.trim(),
                            dosage: doseCtrl.text.trim().isEmpty
                                ? 'As directed'
                                : doseCtrl.text.trim(),
                            expiryDate: date!,
                          ),
                        )
                    : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    if (result == null || !mounted) return;
    setState(() => _medicines.insert(0, result));
    await _save();
  }

  Future<void> _openScanner() async {
    final result = await showModalBottomSheet<_ScanResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _ScanStripSheet(),
    );
    if (result == null || !mounted) return;

    await _showEditDialog(
      name: result.name,
      dosage: result.dosage == 'As directed' ? '' : result.dosage,
      expiry: result.expiry,
      note: result.expiry == null
          ? 'Couldn\'t read the expiry date. Please pick it from the pack.'
          : 'Please check these details against the pack before saving.',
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
            _buildSummaryStrip(context),
            Expanded(
              child: !_loaded
                  ? const Center(child: CircularProgressIndicator())
                  : _medicines.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No medicines yet.\nTap "Scan Strip" or + to add one.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                          itemCount: _medicines.length + 1,
                          itemBuilder: (context, index) {
                            if (index == _medicines.length) {
                              return const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Text(
                                  'Swipe left to delete. Always double-check '
                                  'the date printed on the pack.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.black45),
                                ),
                              );
                            }
                            return _buildMedicineTile(
                                context, _medicines[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScanner,
        backgroundColor: VaidyaAppColors.deepTeal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Scan Strip'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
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
          Expanded(
            child: Text('Medicine Cabinet',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          IconButton(
            tooltip: 'Add manually',
            icon: const Icon(Icons.add_circle_outline,
                color: VaidyaAppColors.deepTeal),
            onPressed: () => _showEditDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip(BuildContext context) {
    final expiredCount =
        _medicines.where((m) => m.status == ExpiryStatus.expired).length;
    final soonCount =
        _medicines.where((m) => m.status == ExpiryStatus.expiringSoon).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: _summaryChip(
              context,
              count: expiredCount,
              label: 'Expired',
              color: VaidyaAppColors.error,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryChip(
              context,
              count: soonCount,
              label: 'Expiring soon',
              color: const Color(0xFFE8A93A),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryChip(
              context,
              count: _medicines.length,
              label: 'Total items',
              color: VaidyaAppColors.deepTeal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryChip(BuildContext context,
      {required int count, required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('$count',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: color)),
          Text(label, style: TextStyle(fontSize: 9.5, color: color)),
        ],
      ),
    );
  }

  Widget _buildMedicineTile(BuildContext context, _Medicine medicine) {
    final color = _colorFor(medicine.status);
    final daysLeft = medicine.daysLeft;
    final String daysText = daysLeft > 0
        ? '$daysLeft days left'
        : daysLeft == 0
            ? 'Expires today'
            : '${-daysLeft} days ago';

    return Dismissible(
      key: ValueKey(medicine.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: VaidyaAppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) {
        setState(() => _medicines.removeWhere((m) => m.id == medicine.id));
        _save();
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: VaidyaAppColors.deepTeal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.medication_rounded,
                    color: VaidyaAppColors.deepTeal, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(medicine.name,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(medicine.dosage,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text('Exp: ${_formatDate(medicine.expiryDate)}',
                        style: const TextStyle(
                            fontSize: 10.5,
                            color: VaidyaAppColors.textSecondary)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _labelFor(medicine.status),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    daysText,
                    style: const TextStyle(
                        fontSize: 9.5, color: VaidyaAppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet camera preview shown when scanning a new strip. Returns a
/// [_ScanResult] (what Gemini read) via Navigator.pop.
class _ScanStripSheet extends StatefulWidget {
  const _ScanStripSheet();

  @override
  State<_ScanStripSheet> createState() => _ScanStripSheetState();
}

class _ScanStripSheetState extends State<_ScanStripSheet> {
  CameraController? _cameraController;
  bool _isScanning = false;

  Future<void> _handleScan() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _isScanning) {
      return;
    }

    setState(() => _isScanning = true);

    try {
      // 1. Take a real photo of the medicine strip.
      final XFile photo = await controller.takePicture();

      // 2. Let Gemini read the name and expiry date.
      final raw = await GeminiService.analyzeImage(
        imageFile: File(photo.path),
        prompt: _stripPrompt,
      );
      final result = _parseScan(raw);

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on GeminiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not read the strip. Please try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _isScanning = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      decoration: const BoxDecoration(
        color: Color(0xFF10181A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LiveCameraPreview(
              borderRadius: 14,
              onControllerReady: (controller) {
                setState(() => _cameraController = controller);
              },
              overlay: _isScanning
                  ? Container(
                      color: Colors.black.withOpacity(0.6),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                                color: VaidyaAppColors.cyanAccent),
                            SizedBox(height: 12),
                            Text('Reading medicine strip...',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Keep the name and expiry date clearly in the frame',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isScanning ? null : _handleScan,
              style: ElevatedButton.styleFrom(
                backgroundColor: VaidyaAppColors.cyanAccent,
                foregroundColor: const Color(0xFF10181A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Capture',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}