import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:vaidya/theme/app_theme.dart';
import '../models/doctor_model.dart';
import 'doctor_profile_screen.dart';
import 'video_call_screen.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// DOCTOR LIST & FILTER SCREEN
/// Powered by DoctorRepository (see lib/models/doctor_model.dart).
///   • Specialty filter chips
///   • Pulsing green "Online Now" badge for doctors available immediately
///   • "Consult Now" → jumps straight into VideoCallScreen (online doctors)
///   • "Book Slot" → goes to DoctorProfileScreen to pick a time
/// ─────────────────────────────────────────────────────────────────────────
class DoctorListScreen extends StatefulWidget {
  final String? initialFilter;

  const DoctorListScreen({super.key, this.initialFilter});

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _filters = ['All', 'Cardiology', 'Dermatology', 'Orthopedics', 'General'];
  late String _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedFilter =
        (widget.initialFilter != null && _filters.contains(widget.initialFilter))
            ? widget.initialFilter!
            : 'All';
  }

  List<Doctor> get _filteredDoctors {
    final query = _searchController.text.trim().toLowerCase();
    final bySpecialty = DoctorRepository.getDoctorsBySpecialty(_selectedFilter);
    if (query.isEmpty) return bySpecialty;
    return bySpecialty
        .where((d) =>
            d.name.toLowerCase().contains(query) || d.specialty.toLowerCase().contains(query))
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildSearchBar(context),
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
          Text('Find Doctor', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search doctor, specialty...',
            prefixIcon: Icon(Icons.search, color: VaidyaAppColors.textSecondary, size: 20),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 40, color: VaidyaAppColors.textSecondary),
            const SizedBox(height: 10),
            Text('No doctors found', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      );
    }

    return AnimationLimiter(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: doctors.length,
        itemBuilder: (context, index) {
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 375),
            child: SlideAnimation(
              verticalOffset: 50.0,
              child: FadeInAnimation(
                child: _buildDoctorCard(context, doctors[index]),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDoctorCard(BuildContext context, Doctor doctor) {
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
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Hero(
                      tag: 'doctor-avatar-${doctor.name}',
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: VaidyaAppColors.meshGradient,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            doctor.name.split(' ').last[0],
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                    if (doctor.isOnline)
                      const Positioned(right: -4, bottom: -4, child: _PulsingOnlineDot()),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(doctor.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
                          ),
                          if (doctor.isOnline) const _OnlineNowBadge(),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(doctor.qualification,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFB020), size: 14),
                          const SizedBox(width: 2),
                          Text('${doctor.rating}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          Text(' (${doctor.reviewCount})',
                              style:
                                  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                          const SizedBox(width: 10),
                          const Icon(Icons.work_outline_rounded,
                              size: 13, color: VaidyaAppColors.textSecondary),
                          const SizedBox(width: 3),
                          Text('${doctor.experienceYears} yrs',
                              style:
                                  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _infoTag(
                  icon: Icons.location_on_outlined,
                  label: '${doctor.distanceKm} km away',
                  color: VaidyaAppColors.cyanAccent,
                ),
                const SizedBox(width: 8),
                _infoTag(
                  icon: Icons.access_time_rounded,
                  label: doctor.nextSlot,
                  color: VaidyaAppColors.emerald,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.currency_rupee_rounded, size: 14, color: VaidyaAppColors.textSecondary),
                Text('${doctor.consultationFee} consultation fee',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DoctorProfileScreen(
                            name: doctor.name,
                            specialization: doctor.specialty,
                            rating: doctor.rating,
                            experienceYears: doctor.experienceYears,
                            hospital: doctor.location,
                          ),
                        ),
                      );
                    },
                    child: const Text('Book Slot'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: doctor.isOnline
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => VideoCallScreen(doctorName: doctor.name),
                              ),
                            );
                          }
                        : null,
                    child: Text(doctor.isOnline ? 'Consult Now' : 'Offline'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTag({required IconData icon, required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// Small pulsing green dot shown on the doctor's avatar corner.
class _PulsingOnlineDot extends StatefulWidget {
  const _PulsingOnlineDot();

  @override
  State<_PulsingOnlineDot> createState() => _PulsingOnlineDotState();
}

class _PulsingOnlineDotState extends State<_PulsingOnlineDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 16,
          height: 16,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: VaidyaAppColors.emerald,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: VaidyaAppColors.emerald.withOpacity(0.5 + _controller.value * 0.4),
                    blurRadius: 4 + _controller.value * 4,
                    spreadRadius: _controller.value * 2,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Small pulsing "Online Now" pill badge shown next to the doctor's name.
class _OnlineNowBadge extends StatefulWidget {
  const _OnlineNowBadge();

  @override
  State<_OnlineNowBadge> createState() => _OnlineNowBadgeState();
}

class _OnlineNowBadgeState extends State<_OnlineNowBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: VaidyaAppColors.emerald.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: 0.6 + _controller.value * 0.4,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: VaidyaAppColors.emerald, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'Online Now',
                style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.w700, color: VaidyaAppColors.emerald),
              ),
            ],
          ),
        );
      },
    );
  }
}