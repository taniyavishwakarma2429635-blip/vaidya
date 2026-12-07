import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../models/hospital_model.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// HOSPITAL DETAIL SCREEN
/// Full-screen destination for the Hero animation that starts on a
/// hospital card in NearbyHospitalsScreen. Larger version of the same
/// info shown on the card, plus the same Call ER / Directions actions.
/// ─────────────────────────────────────────────────────────────────────────
class HospitalDetailScreen extends StatelessWidget {
  final Hospital hospital;

  const HospitalDetailScreen({super.key, required this.hospital});

  Future<void> _callEmergency(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: hospital.emergencyContact);
    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not start the call')));
    }
  }

  Future<void> _openDirections(BuildContext context) async {
    final query = Uri.encodeComponent(hospital.name);
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open Maps')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = hospital.erOpen ? VaidyaAppColors.emerald : const Color(0xFFE8A93A);

    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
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
                          BoxShadow(color: VaidyaAppColors.deepTeal.withOpacity(0.08), blurRadius: 8)
                        ],
                      ),
                      child: const Icon(Icons.arrow_back, color: VaidyaAppColors.textPrimary, size: 16),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('Hospital Details', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Hero(
                        tag: 'hospital-icon-${hospital.id}',
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Icon(Icons.local_hospital_rounded, color: statusColor, size: 38),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(hospital.name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(hospital.status,
                            style:
                                TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _infoRow(context, Icons.location_on_rounded, 'Address', hospital.address),
                    _infoRow(context, Icons.map_rounded, 'Area', hospital.area),
                    _infoRow(context, Icons.near_me_rounded, 'Distance', '${hospital.distanceKm} km away'),
                    _infoRow(context, Icons.phone_rounded, 'Emergency contact', hospital.emergencyContact),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openDirections(context),
                            icon: const Icon(Icons.directions_rounded, size: 16),
                            label: const Text('Directions'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _callEmergency(context),
                            style: ElevatedButton.styleFrom(backgroundColor: VaidyaAppColors.error),
                            icon: const Icon(Icons.call_rounded, size: 16),
                            label: const Text('Call ER'),
                          ),
                        ),
                      ],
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

  Widget _infoRow(BuildContext context, IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: VaidyaAppColors.deepTeal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}