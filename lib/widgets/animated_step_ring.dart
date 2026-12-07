import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// ANIMATED STEP RING
/// A circular progress gauge for the pedometer step count that smoothly
/// animates from 0 up to the current progress every time it mounts (or
/// whenever the step count changes), using TweenAnimationBuilder — no
/// AnimationController/dispose management needed for this simple case.
/// ─────────────────────────────────────────────────────────────────────────
class AnimatedStepRing extends StatelessWidget {
  final int steps;
  final int goal;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color backgroundColor;

  const AnimatedStepRing({
    super.key,
    required this.steps,
    required this.goal,
    this.size = 76,
    this.strokeWidth = 8,
    this.color = VaidyaAppColors.emerald,
    this.backgroundColor = const Color(0x1A007A87), // deepTeal at ~10% opacity
  });

  @override
  Widget build(BuildContext context) {
    final targetProgress = goal > 0 ? (steps / goal).clamp(0.0, 1.0) : 0.0;

    return TweenAnimationBuilder<double>(
      // Re-triggers the tween whenever `targetProgress` changes (e.g. a
      // fresh step-count arrives from PedometerService), always animating
      // smoothly from the previous value to the new one, over 1200ms.
      tween: Tween<double>(begin: 0, end: targetProgress),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        // The step-count number counts up in perfect sync with the ring —
        // both go from 0 to their target over the same 1200ms tween, since
        // animatedValue rises from 0 to targetProgress at the same rate
        // steps would rise from 0 to `steps`.
        final animatedSteps =
            targetProgress > 0 ? ((animatedValue / targetProgress) * steps).round() : 0;

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: animatedValue,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  backgroundColor: backgroundColor,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$animatedSteps',
                    style: TextStyle(
                      fontSize: size * 0.22,
                      fontWeight: FontWeight.w800,
                      color: VaidyaAppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'steps',
                    style: TextStyle(
                      fontSize: size * 0.11,
                      color: VaidyaAppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}