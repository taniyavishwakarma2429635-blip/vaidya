import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vaidya/theme/app_theme.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// EMERGENCY QR VAULT
/// A high-contrast, lock-screen-friendly card a first responder can scan
/// to instantly see critical medical info — no login required. The QR
/// payload should encode a link to a read-only, tokenized public profile
/// (never encode sensitive data directly in the QR itself).
///
/// Requires the qr_flutter package:
///   flutter pub add qr_flutter
/// ─────────────────────────────────────────────────────────────────────────
class EmergencyQrVaultScreen extends StatelessWidget {
  const EmergencyQrVaultScreen({super.key});

  // TODO: replace with the real logged-in user's data, and generate the QR
  // payload as a tokenized URL (e.g. https://vaidya.app/er/<token>) rather
  // than raw personal data, so old QR codes can be revoked if needed.
  static const String userName = 'Taniya Vishwakarma';
  static const String bloodGroup = 'O+';
  static const String allergies = 'Penicillin, Peanuts';
  static const String emergencyContact = '+91 98765 43210 (Mother)';
  static const String primaryPhysician = 'Dr. Meera Shah — City Heart Institute';
  static const String qrPayload = 'https://vaidya.app/er/demo-token-12345';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10181A), // high-contrast dark backdrop
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildHeader(context),
              const SizedBox(height: 24),
              _buildQrCard(context),
              const SizedBox(height: 24),
              _buildCriticalInfo(context),
              const SizedBox(height: 16),
              _buildFooterNote(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Text(
            'Emergency ID Vault',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: VaidyaAppColors.error.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'First responders only',
            style: TextStyle(color: Color(0xFFFF8080), fontSize: 9.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildQrCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: VaidyaAppColors.cyanAccent.withValues(alpha: 0.15), blurRadius: 30),
        ],
      ),
      child: Column(
        children: [
          const Text(
            userName,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: qrPayload,
            version: QrVersions.auto,
            size: 200,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Color(0xFF1A1A1A),
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Scan for critical medical information',
            style: TextStyle(fontSize: 11, color: VaidyaAppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildCriticalInfo(BuildContext context) {
    return Column(
      children: [
        _infoRow(
          icon: Icons.bloodtype_rounded,
          label: 'Blood group',
          value: bloodGroup,
          accentColor: VaidyaAppColors.error,
        ),
        _infoRow(
          icon: Icons.warning_amber_rounded,
          label: 'Severe allergies',
          value: allergies,
          accentColor: const Color(0xFFE8A93A),
        ),
        _infoRow(
          icon: Icons.phone_rounded,
          label: 'Emergency contact',
          value: emergencyContact,
          accentColor: VaidyaAppColors.cyanAccent,
        ),
        _infoRow(
          icon: Icons.medical_services_rounded,
          label: 'Primary physician',
          value: primaryPhysician,
          accentColor: VaidyaAppColors.emerald,
        ),
      ],
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color accentColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10.5)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterNote(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.lock_outline_rounded, color: Colors.white38, size: 14),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'This screen is designed to remain viewable without unlocking your '
            'phone, so responders can access it in an emergency.',
            style: TextStyle(color: Colors.white38, fontSize: 10.5, height: 1.4),
          ),
        ),
      ],
    );
  }
}