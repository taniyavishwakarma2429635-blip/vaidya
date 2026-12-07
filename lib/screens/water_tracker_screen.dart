import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

/// Daily water intake tracker. Saved on the phone (shared_preferences),
/// resets automatically every day, and shows the last 7 days.
class WaterTrackerScreen extends StatefulWidget {
  const WaterTrackerScreen({super.key});

  @override
  State<WaterTrackerScreen> createState() => _WaterTrackerScreenState();
}

class _WaterTrackerScreenState extends State<WaterTrackerScreen> {
  static const _goalKey = 'water_goal';
  static const int _glassMl = 250;

  bool _loading = true;
  int _goal = 8; // glasses per day
  int _count = 0; // glasses today
  List<int> _history = List.filled(7, 0); // oldest ... today
  List<DateTime> _days = [];

  String _key(DateTime d) => 'water_${d.year}-${d.month}-${d.day}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - (6 - i)),
    );
    final history = days.map((d) => prefs.getInt(_key(d)) ?? 0).toList();
    if (!mounted) return;
    setState(() {
      _goal = prefs.getInt(_goalKey) ?? 8;
      _days = days;
      _history = history;
      _count = history.last;
      _loading = false;
    });
  }

  Future<void> _change(int delta) async {
    final next = (_count + delta).clamp(0, 30);
    if (next == _count) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(_days.last), next);
    if (!mounted) return;
    setState(() {
      _count = next;
      _history[_history.length - 1] = next;
    });
  }

  Future<void> _changeGoal(int delta) async {
    final next = (_goal + delta).clamp(4, 20);
    if (next == _goal) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, next);
    if (!mounted) return;
    setState(() => _goal = next);
  }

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
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildControls(),
                                const SizedBox(height: 22),
                                _buildGlasses(),
                                const SizedBox(height: 26),
                                _buildGoalRow(),
                                const SizedBox(height: 26),
                                _buildHistory(),
                                const SizedBox(height: 22),
                                const Text(
                                  'Daily water needs differ from person to person. '
                                  'Ask your doctor if you have a health condition.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.black45, fontSize: 11),
                                ),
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

  // ── Header with progress ring ─────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final progress = _goal == 0 ? 0.0 : (_count / _goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: Column(
        children: [
          Row(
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
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 16),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'Water Tracker',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    builder: (context, value, _) => CircularProgressIndicator(
                      value: value,
                      strokeWidth: 11,
                      backgroundColor: Colors.white.withOpacity(0.15),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.ringBlue),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.water_drop_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(height: 4),
                    Text(
                      '$_count / $_goal',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${_count * _glassMl} ml',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Add / remove buttons ──────────────────────────────────────────────
  Widget _buildControls() {
    final done = _count >= _goal;
    return Column(
      children: [
        if (done)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.ringGreen.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Goal complete! Great job staying hydrated.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: FontWeight.w600, color: AppColors.darkText),
            ),
          ),
        Row(
          children: [
            InkWell(
              onTap: _count > 0 ? () => _change(-1) : null,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Icon(Icons.remove_rounded,
                    color: _count > 0 ? AppColors.darkText : Colors.black26),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _change(1),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add a glass (250 ml)',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.indigoDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Row of glass icons (tap to set) ───────────────────────────────────
  Widget _buildGlasses() {
    final total = _goal > _count ? _goal : _count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Today',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(total, (i) {
            final filled = i < _count;
            return GestureDetector(
              onTap: () => _change((i + 1) - _count),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 44,
                height: 52,
                decoration: BoxDecoration(
                  color: filled
                      ? AppColors.ringBlue.withOpacity(0.18)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: filled ? AppColors.ringBlue : Colors.grey.shade300,
                  ),
                ),
                child: Icon(
                  filled ? Icons.water_drop_rounded : Icons.water_drop_outlined,
                  color: filled ? AppColors.ringBlue : Colors.black26,
                  size: 22,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Goal setting ──────────────────────────────────────────────────────
  Widget _buildGoalRow() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.flag_rounded, color: AppColors.indigoDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Daily goal: $_goal glasses (${_goal * _glassMl} ml)',
                style: AppTextStyles.body
                    .copyWith(fontWeight: FontWeight.w600)),
          ),
          IconButton(
            onPressed: () => _changeGoal(-1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          IconButton(
            onPressed: () => _changeGoal(1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  // ── Last 7 days ───────────────────────────────────────────────────────
  Widget _buildHistory() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final maxVal = [
      _goal,
      ..._history,
    ].reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Last 7 days',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(_history.length, (i) {
                final v = _history[i];
                final h = maxVal == 0 ? 0.0 : (v / maxVal) * 80;
                final reached = v >= _goal;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('$v',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      width: 24,
                      height: h < 4 ? 4 : h,
                      decoration: BoxDecoration(
                        color: reached
                            ? AppColors.ringGreen
                            : AppColors.ringBlue.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      weekdays[_days[i].weekday - 1],
                      style: const TextStyle(
                          fontSize: 10, color: Colors.black54),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}