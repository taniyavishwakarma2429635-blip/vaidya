import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// ─────────────────────────────────────────────────────────────────────────
/// NOTIFICATION SERVICE
/// Schedules daily-recurring local notifications for medicine reminders
/// (e.g. "Take Paracetamol — Morning dose" every day at 8:00 AM).
///
/// Notification IDs are derived deterministically from the medicine name +
/// time slot, so re-scheduling the same medicine/slot just overwrites the
/// previous alarm instead of creating duplicates.
/// ─────────────────────────────────────────────────────────────────────────
class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    tz_data.initializeTimeZones();
    // Hardcoded to India Standard Time since Vaidya targets the Tri-City
    // (Chandigarh/Mohali/Kharar) region. For a multi-region app, use the
    // `flutter_timezone` package to detect the device's real timezone.
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: initSettings);

    // Android 13+ requires this runtime permission for notifications to show.
    await Permission.notification.request();
  }

  /// Maps a dosage-timing phrase (from Gemini OCR, e.g. "Morning & Night"
  /// or "1-0-1") to a list of times of day to fire a reminder.
  static List<TimeOfDayReminder> parseDosageTiming(String dosageTiming) {
    final text = dosageTiming.toLowerCase();
    final reminders = <TimeOfDayReminder>[];

    // Numeric pattern like "1-0-1" — morning/afternoon/night slots.
    final numericParts = text.split(RegExp(r'[-/]')).map((p) => p.trim()).toList();
    final isNumericPattern =
        numericParts.length == 3 && numericParts.every((p) => p == '0' || p == '1');

    if (isNumericPattern) {
      if (numericParts[0] == '1') {
        reminders.add(const TimeOfDayReminder(label: 'Morning', hour: 8, minute: 0));
      }
      if (numericParts[1] == '1') {
        reminders.add(const TimeOfDayReminder(label: 'Afternoon', hour: 14, minute: 0));
      }
      if (numericParts[2] == '1') {
        reminders.add(const TimeOfDayReminder(label: 'Night', hour: 20, minute: 0));
      }
      return reminders;
    }

    // Text pattern like "Morning & Night" / "Morning, Afternoon and Night".
    if (text.contains('morning')) {
      reminders.add(const TimeOfDayReminder(label: 'Morning', hour: 8, minute: 0));
    }
    if (text.contains('afternoon') || text.contains('noon')) {
      reminders.add(const TimeOfDayReminder(label: 'Afternoon', hour: 14, minute: 0));
    }
    if (text.contains('night') || text.contains('evening')) {
      reminders.add(const TimeOfDayReminder(label: 'Night', hour: 20, minute: 0));
    }

    // Fallback: couldn't parse anything recognizable — default to a single
    // morning reminder rather than silently scheduling nothing.
    if (reminders.isEmpty) {
      reminders.add(const TimeOfDayReminder(label: 'Daily', hour: 9, minute: 0));
    }
    return reminders;
  }

  /// Schedules one daily-recurring notification per dosage slot for a
  /// medicine (e.g. "1-0-1" schedules 2 separate daily alarms).
  Future<void> scheduleMedicineReminders({
    required String medicineName,
    required String dosageTiming,
    required String foodRelation,
  }) async {
    await initialize();
    final slots = parseDosageTiming(dosageTiming);

    for (final slot in slots) {
      final id = _notificationId(medicineName, slot.label);
      final scheduledTime = _nextInstanceOfTime(slot.hour, slot.minute);

      await _plugin.zonedSchedule(
        id: id,
        title: 'Time for your medicine 💊',
        body: '$medicineName — ${slot.label} dose ($foodRelation)',
        scheduledDate: scheduledTime,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'vaidya_medicine_reminders',
            'Medicine Reminders',
            channelDescription: 'Daily reminders to take prescribed medicines',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time, // repeats daily at this time
      );
    }
  }

  /// Cancels all reminders for a medicine (all its dosage slots).
  Future<void> cancelMedicineReminders(String medicineName) async {
    for (final label in ['Morning', 'Afternoon', 'Night', 'Daily']) {
      await _plugin.cancel(id: _notificationId(medicineName, label));
    }
  }

  int _notificationId(String medicineName, String slotLabel) {
    return '$medicineName-$slotLabel'.hashCode & 0x7FFFFFFF;
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

class TimeOfDayReminder {
  final String label;
  final int hour;
  final int minute;

  const TimeOfDayReminder({required this.label, required this.hour, required this.minute});
}