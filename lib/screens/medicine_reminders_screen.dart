import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/notification_service.dart';

class _Reminder {
  final String name;
  final List<String> slots; // 'Morning', 'Afternoon', 'Night'
  final String food; // 'Before food', 'After food', ...

  const _Reminder({required this.name, required this.slots, required this.food});

  Map<String, dynamic> toJson() => {'name': name, 'slots': slots, 'food': food};

  factory _Reminder.fromJson(Map<String, dynamic> j) => _Reminder(
        name: (j['name'] ?? '').toString(),
        slots: (j['slots'] is List)
            ? (j['slots'] as List).map((e) => e.toString()).toList()
            : <String>[],
        food: (j['food'] ?? 'Any time').toString(),
      );
}

/// Medicine Reminders: add a medicine, pick when to take it, and the phone
/// rings a daily reminder at those times. Uses [NotificationService].
class MedicineRemindersScreen extends StatefulWidget {
  const MedicineRemindersScreen({super.key});

  @override
  State<MedicineRemindersScreen> createState() =>
      _MedicineRemindersScreenState();
}

class _MedicineRemindersScreenState extends State<MedicineRemindersScreen> {
  static const _storeKey = 'medicine_reminders_v1';

  // Times match NotificationService.parseDosageTiming
  static const Map<String, String> _slotTimes = {
    'Morning': '8:00 AM',
    'Afternoon': '2:00 PM',
    'Night': '8:00 PM',
  };
  static const List<String> _foodOptions = [
    'Before food',
    'After food',
    'With food',
    'Any time',
  ];

  bool _loading = true;
  List<_Reminder> _reminders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeKey);
    var list = <_Reminder>[];
    if (raw != null) {
      try {
        list = (jsonDecode(raw) as List)
            .whereType<Map>()
            .map((e) => _Reminder.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _reminders = list;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _storeKey, jsonEncode(_reminders.map((r) => r.toJson()).toList()));
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.danger : null,
      ),
    );
  }

  // ── Add ───────────────────────────────────────────────────────────────
  Future<void> _addReminder(_Reminder r) async {
    try {
      // Android 12+ may need the "Alarms & reminders" permission for
      // exact daily alarms.
      try {
        final st = await Permission.scheduleExactAlarm.status;
        if (!st.isGranted) await Permission.scheduleExactAlarm.request();
      } catch (_) {}

      // Same medicine name = same alarm IDs, so replace the old one.
      final existing = _reminders.indexWhere(
          (e) => e.name.toLowerCase() == r.name.toLowerCase());
      if (existing != -1) {
        await NotificationService.instance
            .cancelMedicineReminders(_reminders[existing].name);
      }

      await NotificationService.instance.scheduleMedicineReminders(
        medicineName: r.name,
        dosageTiming: r.slots.join(' & '),
        foodRelation: r.food,
      );

      setState(() {
        if (existing != -1) _reminders.removeAt(existing);
        _reminders.insert(0, r);
      });
      await _save();
      _toast('Reminder set for ${r.name}');
    } catch (e) {
      _toast(
        'Could not set the reminder. Please allow notifications and '
        '"Alarms & reminders" for this app in phone Settings.',
        error: true,
      );
    }
  }

  // ── Delete ────────────────────────────────────────────────────────────
  Future<void> _confirmDelete(_Reminder r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete reminder?'),
        content: Text('You will no longer get reminders for ${r.name}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await NotificationService.instance.cancelMedicineReminders(r.name);
    } catch (_) {}
    setState(() => _reminders.remove(r));
    await _save();
  }

  // ── Add sheet ─────────────────────────────────────────────────────────
  void _showAddSheet() {
    final nameController = TextEditingController();
    final selectedSlots = <String>{'Morning'};
    var food = 'After food';
    String? sheetError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Add medicine reminder',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    )),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Medicine name (as written on the strip)',
                    prefixIcon: const Icon(Icons.medication_rounded, size: 20),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('When to take it',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slotTimes.entries.map((e) {
                    final selected = selectedSlots.contains(e.key);
                    return FilterChip(
                      label: Text('${e.key}  ${e.value}'),
                      selected: selected,
                      onSelected: (v) => setSheet(() {
                        if (v) {
                          selectedSlots.add(e.key);
                        } else {
                          selectedSlots.remove(e.key);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text('Food',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _foodOptions.map((f) {
                    return ChoiceChip(
                      label: Text(f),
                      selected: food == f,
                      onSelected: (_) => setSheet(() => food = f),
                    );
                  }).toList(),
                ),
                if (sheetError != null) ...[
                  const SizedBox(height: 12),
                  Text(sheetError!,
                      style: const TextStyle(
                          color: Colors.red, fontSize: 12.5)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameController.text.trim();
                      if (name.isEmpty) {
                        setSheet(() => sheetError = 'Please enter the medicine name.');
                        return;
                      }
                      if (selectedSlots.isEmpty) {
                        setSheet(() => sheetError = 'Pick at least one time.');
                        return;
                      }
                      // keep morning -> afternoon -> night order
                      final ordered = _slotTimes.keys
                          .where(selectedSlots.contains)
                          .toList();
                      Navigator.of(sheetContext).pop();
                      _addReminder(
                          _Reminder(name: name, slots: ordered, food: food));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.indigoDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Set reminder',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────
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
                _buildHeader(context),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FC),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _reminders.isEmpty
                            ? _buildEmpty()
                            : ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 24, 20, 100),
                                children: [
                                  ..._reminders.map(_buildCard),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Reminders repeat every day. If a reminder does not ring, '
                                    'allow notifications and "Alarms & reminders" for this app, '
                                    'and turn off battery saver for it.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: Colors.black45, fontSize: 11),
                                  ),
                                ],
                              ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        backgroundColor: AppColors.indigoDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('Add reminder'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.arrow_back, color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Medicine Reminders',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const Icon(Icons.alarm_rounded, color: Colors.white70),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.alarm_add_rounded, size: 54, color: Colors.black26),
            SizedBox(height: 14),
            Text(
              'No reminders yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
              'Tap "Add reminder" and the phone will remind you\nevery day to take your medicine on time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(_Reminder r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.ringOrange.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_rounded,
                color: AppColors.ringOrange, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(r.food, style: AppTextStyles.muted),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: r.slots.map((s) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.indigoDark.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$s  ${_slotTimes[s] ?? ''}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _confirmDelete(r),
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.danger,
          ),
        ],
      ),
    );
  }
}