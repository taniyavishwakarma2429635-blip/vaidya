import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vaidya/theme/app_theme.dart';

class _NearbyDoctor {
  final String name;
  final String specialty;
  final double distanceKm;
  final double rating;
  final String nextSlot;
  final bool isOpenNow;
  final String clinicName;

  const _NearbyDoctor({
    required this.name,
    required this.specialty,
    required this.distanceKm,
    required this.rating,
    required this.nextSlot,
    required this.isOpenNow,
    required this.clinicName,
  });
}

/// ─────────────────────────────────────────────────────────────────────────
/// NEARBY DOCTORS & CLINICS FINDER
/// Location-aware list of doctors within ~10km. Distances shown here are
/// mock data — see the TODO for wiring real geolocation + a places/doctor
/// directory API. "Directions" opens Google Maps via url_launcher.
/// ─────────────────────────────────────────────────────────────────────────
class NearbyDoctorsScreen extends StatefulWidget {
  const NearbyDoctorsScreen({super.key});

  @override
  State<NearbyDoctorsScreen> createState() => _NearbyDoctorsScreenState();
}

class _NearbyDoctorsScreenState extends State<NearbyDoctorsScreen> {
  final List<String> _filters = [
    'All',
    'Cardiologist',
    'General Physician',
    'Pediatrician',
    'Open Now'
  ];
  String _selectedFilter = 'All';

  // TODO: replace with real data from a geolocation + doctor directory API
  // (e.g. Google Places API "doctor" search, filtered by user's current
  // location via the `geolocator` package).
  final List<_NearbyDoctor> _doctors = const [
    _NearbyDoctor(
      name: 'Dr. Meera Shah',
      specialty: 'Cardiologist',
      distanceKm: 1.4,
      rating: 4.9,
      nextSlot: 'Today, 4:30 PM',
      isOpenNow: true,
      clinicName: 'City Heart Institute',
    ),
    _NearbyDoctor(
      name: 'Dr. Arjun Rao',
      specialty: 'General Physician',
      distanceKm: 2.1,
      rating: 4.8,
      nextSlot: 'Today, 6:00 PM',
      isOpenNow: true,
      clinicName: 'Sunrise Family Clinic',
    ),
    _NearbyDoctor(
      name: 'Dr. Priya Nair',
      specialty: 'Pediatrician',
      distanceKm: 3.6,
      rating: 4.9,
      nextSlot: 'Tomorrow, 10:00 AM',
      isOpenNow: false,
      clinicName: 'Little Stars Children\'s Hospital',
    ),
    _NearbyDoctor(
      name: 'Dr. Chester Huff',
      specialty: 'Cardiologist',
      distanceKm: 5.8,
      rating: 4.6,
      nextSlot: 'Today, 8:00 PM',
      isOpenNow: true,
      clinicName: 'Metro Cardiac Center',
    ),
    _NearbyDoctor(
      name: 'Dr. Leslie Alexander',
      specialty: 'General Physician',
      distanceKm: 7.2,
      rating: 4.7,
      nextSlot: 'Tomorrow, 9:00 AM',
      isOpenNow: false,
      clinicName: 'Neuro Care Center',
    ),
  ];

  List<_NearbyDoctor> get _filteredDoctors {
    if (_selectedFilter == 'All') return _doctors;
    if (_selectedFilter == 'Open Now') return _doctors.where((d) => d.isOpenNow).toList();
    return _doctors.where((d) => d.specialty == _selectedFilter).toList();
  }

  Future<void> _openDirections(String clinicName) async {
    final query = Uri.encodeComponent(clinicName);
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open Maps')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildFilterChips(context),
            const SizedBox(height: 8),
            Expanded(child: _buildDoctorList(context)),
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
                  BoxShadow(color: VaidyaAppColors.deepTeal.withOpacity(0.08), blurRadius: 8)
                ],
              ),
              child: const Icon(Icons.arrow_back, color: VaidyaAppColors.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nearby Doctors', style: Theme.of(context).textTheme.titleLarge),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 12, color: VaidyaAppColors.emerald),
                    const SizedBox(width: 3),
                    Text('Within 10 km of your location',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = filter == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = filter),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected ? VaidyaAppColors.deepTeal : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: isSelected ? null : Border.all(color: const Color(0xFFE1E8E7)),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? Colors.white : VaidyaAppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDoctorList(BuildContext context) {
    final doctors = _filteredDoctors;
    if (doctors.isEmpty) {
      return Center(
        child: Text('No doctors found nearby', style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: doctors.length,
      itemBuilder: (context, index) => _buildDoctorCard(context, doctors[index]),
    );
  }

  Widget _buildDoctorCard(BuildContext context, _NearbyDoctor doctor) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: VaidyaAppColors.meshGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      doctor.name.split(' ').last[0],
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor.name,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(doctor.specialty, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFB020), size: 14),
                          const SizedBox(width: 2),
                          Text(doctor.rating.toString(),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: VaidyaAppColors.cyanAccent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${doctor.distanceKm} km away',
                          style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: VaidyaAppColors.cyanAccent)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: (doctor.isOpenNow ? VaidyaAppColors.emerald : VaidyaAppColors.error)
                            .withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        doctor.isOpenNow ? 'Open now' : 'Closed',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: doctor.isOpenNow ? VaidyaAppColors.emerald : VaidyaAppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_city_rounded, size: 13, color: VaidyaAppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(doctor.clinicName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ),
                const Icon(Icons.access_time_rounded, size: 13, color: VaidyaAppColors.textSecondary),
                const SizedBox(width: 4),
                Text(doctor.nextSlot,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openDirections(doctor.clinicName),
                    icon: const Icon(Icons.directions_rounded, size: 16),
                    label: const Text('Directions'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // TODO: navigate to DoctorProfileScreen with this doctor's data
                    },
                    child: const Text('Book'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}