import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

/// Emergency SOS screen — one-tap call to emergency services, and sharing
/// the user's current GPS location via WhatsApp or SMS.
///
/// NOTE: WhatsApp's real "live location" (15 min / 1 hr) cannot be started
/// from another app. This screen sends a Google Maps link of the CURRENT
/// location instead.
class EmergencySosScreen extends StatefulWidget {
  const EmergencySosScreen({super.key});

  @override
  State<EmergencySosScreen> createState() => _EmergencySosScreenState();
}

class _EmergencySosScreenState extends State<EmergencySosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  bool _isSendingLocation = false;

  static const _contacts = [
    _EmergencyContact(
      label: 'Emergency (All services)',
      number: '112',
      icon: Icons.sos_rounded,
    ),
    _EmergencyContact(
      label: 'Ambulance',
      number: '108',
      icon: Icons.local_hospital_rounded,
    ),
    _EmergencyContact(
      label: 'Police',
      number: '100',
      icon: Icons.local_police_rounded,
    ),
    _EmergencyContact(
      label: 'Fire',
      number: '101',
      icon: Icons.local_fire_department_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ── Calling ───────────────────────────────────────────────────────────
  Future<void> _call(String number) async {
    try {
      final uri = Uri(scheme: 'tel', path: number);
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) _showError('Could not start a call to $number');
    } catch (e) {
      _showError('Could not start a call to $number');
    }
  }

  // ── Location sharing ──────────────────────────────────────────────────
  Future<void> _share({required bool whatsapp}) async {
    if (_isSendingLocation) return;
    setState(() => _isSendingLocation = true);

    try {
      final position = await _getCurrentLocation();
      if (position != null) {
        final message = _buildMessage(position);
        if (whatsapp) {
          await _openWhatsApp(message);
        } else {
          await _openSms(message);
        }
      }
    } catch (e) {
      _showError('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _isSendingLocation = false);
    }
  }

  String _buildMessage(Position p) {
    return 'EMERGENCY! I need immediate medical help. '
        'My location: https://maps.google.com/?q=${p.latitude},${p.longitude}';
  }

  Future<Position?> _getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('Please turn on Location (GPS) to share your location.');
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('Location permission is required to share your location.');
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showError(
        'Location permission permanently denied. Please enable it from app settings.',
      );
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  /// Opens WhatsApp with the message ready. No number is given, so
  /// WhatsApp lets the user pick any contact (e.g. Ajji). User taps Send.
  Future<void> _openWhatsApp(String message) async {
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        _showError('Could not open WhatsApp. Is it installed?');
      }
    } catch (e) {
      _showError('Could not open WhatsApp. Is it installed?');
    }
  }

  /// Opens the SMS app with the message ready.
  /// (Uri.encodeComponent is used so spaces show as spaces, not "+".)
  Future<void> _openSms(String message) async {
    final uri = Uri.parse('sms:?body=${Uri.encodeComponent(message)}');
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        _showError('Could not open the messaging app on this device.');
      }
    } catch (e) {
      _showError('Could not open the messaging app on this device.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────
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
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Emergency SOS',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    children: [
                      Text(
                        'Tap the button below for immediate help',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 22),
                      GestureDetector(
                        onTap: () => _call(_contacts.first.number),
                        child: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Container(
                              width: 160,
                              height: 160,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.danger,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.danger.withOpacity(0.5),
                                    blurRadius: 30 * _pulseAnimation.value,
                                    spreadRadius: 4 * _pulseAnimation.value,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.sos_rounded,
                                        color: Colors.white, size: 40),
                                    SizedBox(height: 6),
                                    Text(
                                      'SOS',
                                      style: TextStyle(
                                        fontFamily: AppTextStyles.fontFamily,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FC),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ShareTile(
                            icon: Icons.chat_rounded,
                            title: 'Share Location on WhatsApp',
                            subtitle: 'Sends a Google Maps link of where you are',
                            loading: _isSendingLocation,
                            onTap: () => _share(whatsapp: true),
                          ),
                          _ShareTile(
                            icon: Icons.share_location_rounded,
                            title: 'Share Location via SMS',
                            subtitle: 'Sends your GPS location as a text message',
                            loading: _isSendingLocation,
                            onTap: () => _share(whatsapp: false),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Emergency services',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ..._contacts.map(
                            (contact) => _EmergencyContactTile(
                              contact: contact,
                              onTap: () => _call(contact.number),
                            ),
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
}

class _ShareTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool loading;
  final VoidCallback onTap;

  const _ShareTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.danger.withOpacity(0.25)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.danger, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: AppTextStyles.body
                              .copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: AppTextStyles.muted),
                    ],
                  ),
                ),
                if (loading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmergencyContact {
  final String label;
  final String number;
  final IconData icon;

  const _EmergencyContact({
    required this.label,
    required this.number,
    required this.icon,
  });
}

class _EmergencyContactTile extends StatelessWidget {
  final _EmergencyContact contact;
  final VoidCallback onTap;

  const _EmergencyContactTile({required this.contact, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(contact.icon, color: AppColors.danger, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(contact.label,
                          style: AppTextStyles.body
                              .copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(contact.number, style: AppTextStyles.muted),
                    ],
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.call_rounded,
                      color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}