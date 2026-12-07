import 'package:flutter/material.dart';
import 'package:vaidya/theme/app_theme.dart';

class _FirstAidCategory {
  final String title;
  final IconData icon;
  final Color color;
  final List<_FirstAidStep> steps;

  const _FirstAidCategory({
    required this.title,
    required this.icon,
    required this.color,
    required this.steps,
  });
}

class _FirstAidStep {
  final String title;
  final String description;
  final IconData icon;

  const _FirstAidStep({required this.title, required this.description, required this.icon});
}

/// ─────────────────────────────────────────────────────────────────────────
/// INTERACTIVE FIRST-AID VISUAL GUIDE
/// All content is hardcoded locally (no network calls) — this screen is
/// fully usable offline, which matters for a first-aid reference that
/// might be needed without signal. Content is simplified guidance only;
/// always call emergency services for serious situations (see the
/// disclaimer banner).
/// ─────────────────────────────────────────────────────────────────────────
class FirstAidGuideScreen extends StatelessWidget {
  const FirstAidGuideScreen({super.key});

  static const List<_FirstAidCategory> _categories = [
    _FirstAidCategory(
      title: 'Burns',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFE8A93A),
      steps: [
        _FirstAidStep(
          title: 'Cool the burn',
          description:
              'Hold the burned area under cool (not ice-cold) running water for 10-20 minutes.',
          icon: Icons.water_drop_rounded,
        ),
        _FirstAidStep(
          title: 'Remove tight items',
          description:
              'Gently remove rings, watches, or tight clothing near the burn before swelling starts.',
          icon: Icons.watch_off_rounded,
        ),
        _FirstAidStep(
          title: 'Cover loosely',
          description:
              'Cover with a clean, non-fluffy cloth or cling film. Do not apply ice, butter, or ointments.',
          icon: Icons.healing_rounded,
        ),
        _FirstAidStep(
          title: 'Seek medical help',
          description:
              'For burns larger than a palm, on the face, or that blister severely, get medical care immediately.',
          icon: Icons.local_hospital_rounded,
        ),
      ],
    ),
    _FirstAidCategory(
      title: 'CPR',
      icon: Icons.favorite_rounded,
      color: Color(0xFFE23D3D),
      steps: [
        _FirstAidStep(
          title: 'Check responsiveness',
          description:
              'Tap the person\'s shoulders and shout. Call emergency services immediately if unresponsive.',
          icon: Icons.person_search_rounded,
        ),
        _FirstAidStep(
          title: 'Position hands',
          description:
              'Place the heel of one hand on the center of the chest, other hand on top, fingers interlocked.',
          icon: Icons.pan_tool_rounded,
        ),
        _FirstAidStep(
          title: 'Push hard and fast',
          description: 'Compress at least 5cm deep, at a rate of 100-120 compressions per minute.',
          icon: Icons.speed_rounded,
        ),
        _FirstAidStep(
          title: 'Continue until help arrives',
          description:
              'Keep going without stopping until emergency responders take over or the person responds.',
          icon: Icons.timer_rounded,
        ),
      ],
    ),
    _FirstAidCategory(
      title: 'Cuts',
      icon: Icons.healing_rounded,
      color: VaidyaAppColors.cyanAccent,
      steps: [
        _FirstAidStep(
          title: 'Apply pressure',
          description: 'Press a clean cloth firmly on the wound to stop bleeding.',
          icon: Icons.back_hand_rounded,
        ),
        _FirstAidStep(
          title: 'Clean the wound',
          description: 'Once bleeding slows, rinse gently with clean water to remove dirt.',
          icon: Icons.water_drop_rounded,
        ),
        _FirstAidStep(
          title: 'Cover it',
          description: 'Apply a sterile bandage or dressing to protect the wound.',
          icon: Icons.medical_information_rounded,
        ),
        _FirstAidStep(
          title: 'Watch for infection',
          description: 'If it doesn\'t stop bleeding, is deep, or shows signs of infection, see a doctor.',
          icon: Icons.remove_red_eye_rounded,
        ),
      ],
    ),
    _FirstAidCategory(
      title: 'Choking',
      icon: Icons.air_rounded,
      color: VaidyaAppColors.deepTeal,
      steps: [
        _FirstAidStep(
          title: 'Ask "Are you choking?"',
          description:
              'If they can cough or speak, encourage them to keep coughing. Do not intervene yet.',
          icon: Icons.record_voice_over_rounded,
        ),
        _FirstAidStep(
          title: '5 back blows',
          description:
              'If they can\'t breathe, lean them forward and give 5 firm back blows between the shoulder blades.',
          icon: Icons.back_hand_rounded,
        ),
        _FirstAidStep(
          title: '5 abdominal thrusts',
          description:
              'Stand behind them, fist above navel, and give 5 quick inward-and-upward thrusts.',
          icon: Icons.compress_rounded,
        ),
        _FirstAidStep(
          title: 'Call for help',
          description:
              'If the object doesn\'t dislodge after a few rounds, call emergency services immediately.',
          icon: Icons.call_rounded,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildOfflineBanner(context),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.05,
                ),
                itemCount: _categories.length,
                itemBuilder: (context, index) => _buildCategoryCard(context, _categories[index]),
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
                  BoxShadow(color: VaidyaAppColors.deepTeal.withOpacity(0.08), blurRadius: 8),
                ],
              ),
              child: const Icon(Icons.arrow_back, color: VaidyaAppColors.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text('First-Aid Guide', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: VaidyaAppColors.emerald.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.offline_bolt_rounded, color: VaidyaAppColors.emerald, size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Works fully offline — always call emergency services for serious situations.',
              style: TextStyle(fontSize: 10.5, color: VaidyaAppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, _FirstAidCategory category) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => _FirstAidStepsScreen(category: category)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, color: category.color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(category.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15)),
            const SizedBox(height: 2),
            Text('${category.steps.length} steps', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Step-by-step walkthrough for a single first-aid category, with a
/// progressive dot indicator and Next/Back navigation.
class _FirstAidStepsScreen extends StatefulWidget {
  final _FirstAidCategory category;

  const _FirstAidStepsScreen({required this.category});

  @override
  State<_FirstAidStepsScreen> createState() => _FirstAidStepsScreenState();
}

class _FirstAidStepsScreenState extends State<_FirstAidStepsScreen> {
  int _currentStep = 0;

  @override
  Widget build(BuildContext context) {
    final step = widget.category.steps[_currentStep];
    final isLastStep = _currentStep == widget.category.steps.length - 1;

    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildProgressDots(context),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: widget.category.color.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(step.icon, color: widget.category.color, size: 44),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Step ${_currentStep + 1} of ${widget.category.steps.length}',
                      style: const TextStyle(fontSize: 11, color: VaidyaAppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      step.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            _buildNavButtons(context, isLastStep),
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
                  BoxShadow(color: VaidyaAppColors.deepTeal.withOpacity(0.08), blurRadius: 8),
                ],
              ),
              child: const Icon(Icons.close, color: VaidyaAppColors.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text(widget.category.title, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildProgressDots(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(widget.category.steps.length, (i) {
          final isActive = i == _currentStep;
          final isDone = i < _currentStep;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive || isDone
                  ? widget.category.color
                  : widget.category.color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNavButtons(BuildContext context, bool isLastStep) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _currentStep--),
                child: const Text('Back'),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () {
                if (isLastStep) {
                  Navigator.of(context).pop();
                } else {
                  setState(() => _currentStep++);
                }
              },
              child: Text(isLastStep ? 'Done' : 'Next step'),
            ),
          ),
        ],
      ),
    );
  }
}