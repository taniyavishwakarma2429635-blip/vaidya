import 'dart:ui';
import 'package:flutter/material.dart';

/// A semi-transparent, blurred "frosted glass" card — the glassmorphism
/// building block reused across Voice Bar, First-Aid Guide, Medicine
/// Cabinet, QR Vault, and Lab Report Simplifier.
///
/// Works best layered on top of a colored/gradient background (the blur
/// has nothing to blur if the background behind it is flat white).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final Color tint;
  final double tintOpacity;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 20,
    this.blurSigma = 10,
    this.tint = Colors.white,
    this.tintOpacity = 0.55,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint.withOpacity(tintOpacity),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}