import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import 'payment_screen.dart';
import 'video_call_screen.dart';

class DoctorProfileScreen extends StatefulWidget {
  final String name;
  final String specialization;
  final double rating;
  final int experienceYears;
  final String hospital;

  const DoctorProfileScreen({
    super.key,
    required this.name,
    required this.specialization,
    required this.rating,
    required this.experienceYears,
    required this.hospital,
  });

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  static const String consultationFee = '₹300';

  int _selectedDateIndex = 0;
  String? _selectedTimeSlot;

  final List<String> _timeSlots = [
    '9:00 AM', '9:30 AM', '10:00 AM', '10:30 AM',
    '11:30 AM', '2:00 PM', '2:30 PM', '4:00 PM',
  ];
  // A couple of slots are shown as already booked, for realism.
  final Set<String> _unavailableSlots = {'10:00 AM', '2:30 PM'};

  List<DateTime> get _upcomingDates =>
      List.generate(7, (i) => DateTime.now().add(Duration(days: i)));

  bool get _canBook => _selectedTimeSlot != null;

  void _startVideoCall() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VideoCallScreen(doctorName: widget.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDoctorCard(),
                    const SizedBox(height: 22),
                    _buildAboutSection(),
                    const SizedBox(height: 22),
                    _buildDateSelector(),
                    const SizedBox(height: 18),
                    _buildTimeSlotGrid(),
                  ],
                ),
              ),
            ),
            _buildBookButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColors.paleTeal2,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back, color: AppColors.darkText, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          const Text(
            'Doctor Profile',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.indigoGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigoDark.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Hero(
            tag: 'doctor-avatar-${widget.name}',
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  widget.name.split(' ').last[0],
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(widget.name,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              )),
          const SizedBox(height: 2),
          Text(widget.specialization,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                color: Colors.white.withOpacity(0.85),
              )),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StatItem(
                icon: Icons.star_rounded,
                value: widget.rating.toString(),
                label: 'Rating',
              ),
              _statDivider(),
              _StatItem(
                icon: Icons.work_outline_rounded,
                value: '${widget.experienceYears}',
                label: 'Years exp.',
              ),
              _statDivider(),
              const _StatItem(
                icon: Icons.people_alt_outlined,
                value: '1.2k+',
                label: 'Patients',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statDivider() => Container(
        width: 1,
        height: 30,
        color: Colors.white.withOpacity(0.25),
      );

  Widget _buildAboutSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('About',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 8),
        Text(
          '${widget.name} is a ${widget.specialization.toLowerCase()} specialist '
          'with ${widget.experienceYears}+ years of experience, currently '
          'practicing at ${widget.hospital}. Known for a patient-first '
          'approach and clear, practical guidance.',
          style: AppTextStyles.body.copyWith(fontSize: 12.5, height: 1.5),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.location_on_outlined, size: 14, color: AppColors.mutedText),
            const SizedBox(width: 4),
            Expanded(
              child: Text(widget.hospital,
                  style: AppTextStyles.muted.copyWith(fontSize: 11.5)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDateSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Select date',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
            )),
        const SizedBox(height: 12),
        SizedBox(
          height: 74,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _upcomingDates.length,
            itemBuilder: (context, index) {
              final date = _upcomingDates[index];
              final isSelected = index == _selectedDateIndex;
              const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

              return GestureDetector(
                onTap: () => setState(() {
                  _selectedDateIndex = index;
                  _selectedTimeSlot = null;
                }),
                child: Container(
                  width: 56,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.indigoGradient : null,
                    color: isSelected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isSelected ? null : Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        weekdayLabels[date.weekday - 1],
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 10,
                          color: isSelected ? Colors.white70 : AppColors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date.day.toString(),
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.darkText,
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
    );
  }

  Widget _buildTimeSlotGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Select time',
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
          children: _timeSlots.map((slot) {
            final isUnavailable = _unavailableSlots.contains(slot);
            final isSelected = _selectedTimeSlot == slot;

            return GestureDetector(
              onTap: isUnavailable ? null : () => setState(() => _selectedTimeSlot = slot),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppColors.indigoGradient : null,
                  color: isUnavailable
                      ? const Color(0xFFF0F0F0)
                      : (isSelected ? null : Colors.white),
                  borderRadius: BorderRadius.circular(12),
                  border: (isSelected || isUnavailable)
                      ? null
                      : Border.all(color: AppColors.cardBorder),
                ),
                child: Text(
                  slot,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isUnavailable
                        ? AppColors.mutedText.withOpacity(0.6)
                        : (isSelected ? Colors.white : AppColors.darkText),
                    decoration: isUnavailable ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBookButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Video call button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _startVideoCall,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.indigoDark,
                side: const BorderSide(color: AppColors.indigoDark),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.videocam_rounded, size: 20),
              label: const Text(
                'Start Video Call',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Book appointment button (unchanged)
          PrimaryButton(
            label: _canBook
                ? 'Book appointment — $consultationFee'
                : 'Select a time slot',
            onPressed: _canBook
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaymentScreen(
                          planTitle: 'Consultation with ${widget.name}',
                          amount: consultationFee,
                        ),
                      ),
                    );
                  }
                : () {},
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFFFB020), size: 16),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            )),
        Text(label,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 9.5,
              color: Colors.white.withOpacity(0.8),
            )),
      ],
    );
  }
}