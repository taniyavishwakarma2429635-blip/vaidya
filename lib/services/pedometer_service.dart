import 'dart:async';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// PEDOMETER SERVICE
/// Wraps the device's hardware step-counter sensor to produce a "steps
/// taken TODAY" number, even though the underlying sensor only ever
/// reports a running total since the phone last rebooted.
///
/// Exact 0-start & daily reset logic:
///   - On app launch/init, the first sensor reading is captured as
///     `_baselineSteps`.
///   - `_baselineSteps` and `_lastSavedDate` are persisted in
///     SharedPreferences, so the count survives app restarts within the
///     same day.
///   - displaySteps = currentSensorSteps - _baselineSteps
///   - If DateTime.now()'s day differs from `_lastSavedDate`,
///     `_baselineSteps` is reset to the current sensor reading, so
///     displaySteps automatically drops back to 0 every midnight.
///
/// This only works on a real Android/iOS device — there is no step sensor
/// in a desktop browser, so this cannot be tested via `flutter run -d chrome`.
/// ─────────────────────────────────────────────────────────────────────────
class PedometerService {
  PedometerService._internal();
  static final PedometerService instance = PedometerService._internal();

  static const String _prefsDateKey = 'vaidya_steps_last_saved_date';
  static const String _prefsBaselineKey = 'vaidya_steps_baseline';

  StreamSubscription<StepCount>? _subscription;
  final StreamController<int> _stepsController = StreamController<int>.broadcast();

  String? _lastSavedDate;
  int _baselineSteps = 0;
  int _currentSensorSteps = 0;
  bool _initialized = false;

  /// Live stream of TODAY's step count (already midnight-adjusted).
  /// The dashboard UI listens to this with a StreamBuilder.
  Stream<int> get stepsStream => _stepsController.stream;

  int get displaySteps {
    final result = _currentSensorSteps - _baselineSteps;
    return result < 0 ? 0 : result;
  }

  /// Call this once, early (e.g. in the dashboard screen's initState).
  /// Safe to call multiple times — subsequent calls are ignored.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _requestPermission();
    await _loadPersistedBaseline();

    _subscription = Pedometer.stepCountStream.listen(
      _handleStepEvent,
      onError: (Object error) {
        // TODO: surface this to the UI (e.g. "Step tracking unavailable on
        // this device") if you want to show an explicit error state.
      },
      cancelOnError: false,
    );
  }

  /// Requests the platform-specific permission needed to read step data.
  ///   - Android: ACTIVITY_RECOGNITION (Android 10+ requires this at runtime)
  ///   - iOS: Motion & Fitness (CoreMotion) — iOS prompts automatically the
  ///     first time the pedometer stream is used, PROVIDED your Info.plist
  ///     has an `NSMotionUsageDescription` entry.
  Future<void> _requestPermission() async {
    final status = await Permission.activityRecognition.status;
    if (!status.isGranted) {
      await Permission.activityRecognition.request();
    }
  }

  Future<void> _loadPersistedBaseline() async {
    final prefs = await SharedPreferences.getInstance();
    _lastSavedDate = prefs.getString(_prefsDateKey);
    _baselineSteps = prefs.getInt(_prefsBaselineKey) ?? 0;
  }

  Future<void> _persistBaseline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsDateKey, _lastSavedDate ?? _todayKey());
    await prefs.setInt(_prefsBaselineKey, _baselineSteps);
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Handles every raw step-count event from the hardware sensor. This is
  /// where the midnight-reset check happens — it runs on every event,
  /// since the stream is our only reliable "clock tick" while the app is
  /// alive.
  void _handleStepEvent(StepCount event) {
    final int currentSensorSteps = event.steps;
    _currentSensorSteps = currentSensorSteps;
    final todayKey = _todayKey();

    if (_lastSavedDate == null) {
      // Very first run ever, or first reading after init — capture the
      // baseline so today starts at 0 instead of the phone's lifetime
      // step count.
      _lastSavedDate = todayKey;
      _baselineSteps = currentSensorSteps;
      _persistBaseline();
    } else if (_lastSavedDate != todayKey) {
      // Date has rolled over past midnight — reset the baseline to
      // today's first raw reading, so displaySteps drops back to 0.
      _lastSavedDate = todayKey;
      _baselineSteps = currentSensorSteps;
      _persistBaseline();
    }

    _stepsController.add(displaySteps);
  }

  /// Call this from the UI's lifecycle observer (didChangeAppLifecycleState
  /// -> resumed) to catch the case where the app was in the background
  /// across midnight — forces a date check without waiting for the user's
  /// next physical step.
  Future<void> checkForMidnightRolloverOnResume() async {
    final todayKey = _todayKey();
    if (_lastSavedDate != null && _lastSavedDate != todayKey) {
      // No fresh raw reading yet, so optimistically show 0 until the next
      // real step event arrives and sets the true baseline.
      _lastSavedDate = todayKey;
      _baselineSteps = _currentSensorSteps;
      await _persistBaseline();
      _stepsController.add(0);
    }
  }

  void dispose() {
    _subscription?.cancel();
    _stepsController.close();
    _initialized = false;
  }
}