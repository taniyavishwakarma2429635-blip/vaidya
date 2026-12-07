/// ─────────────────────────────────────────────────────────────────────────
/// DOCTOR MODEL
/// Represents a single doctor's profile — used across the doctor list,
/// doctor profile, and video call screens.
/// ─────────────────────────────────────────────────────────────────────────
class Doctor {
  final String id;
  final String name;
  final String qualification;
  final String specialty;
  final int experienceYears;
  final double rating;
  final int reviewCount;
  final int consultationFee;
  final bool isOnline;
  final String imageUrl;
  final List<String> availableSlots;
  final String location;
  final double distanceKm;

  const Doctor({
    required this.id,
    required this.name,
    required this.qualification,
    required this.specialty,
    required this.experienceYears,
    required this.rating,
    required this.reviewCount,
    required this.consultationFee,
    required this.isOnline,
    required this.imageUrl,
    required this.availableSlots,
    required this.location,
    required this.distanceKm,
  });

  /// Convenience getter — the soonest slot to show on a doctor card.
  String get nextSlot => availableSlots.isNotEmpty ? availableSlots.first : 'No slots today';
}

/// ─────────────────────────────────────────────────────────────────────────
/// DOCTOR REPOSITORY
/// Mock data source standing in for a real backend (Firestore / REST API).
/// Swap the TODO'd method bodies for real network calls when ready —
/// the rest of the app only depends on this class's public methods, so
/// no screen code needs to change.
/// ─────────────────────────────────────────────────────────────────────────
class DoctorRepository {
  // TODO: replace this hardcoded list with a real fetch from
  // Firestore/your backend (e.g. FirebaseFirestore.instance.collection('doctors').get()).
  static const List<Doctor> _doctors = [
    Doctor(
      id: 'doc_001',
      name: 'Dr. Rajesh Sharma',
      qualification: 'MBBS, MD - Cardiology',
      specialty: 'Cardiology',
      experienceYears: 12,
      rating: 4.9,
      reviewCount: 482,
      consultationFee: 500,
      isOnline: true,
      imageUrl: '',
      availableSlots: ['10:30 AM Today', '2:00 PM Today', '5:30 PM Today'],
      location: 'City Heart Institute, Andheri',
      distanceKm: 1.2,
    ),
    Doctor(
      id: 'doc_002',
      name: 'Dr. Ananya Iyer',
      qualification: 'MBBS, DDVL - Dermatology',
      specialty: 'Dermatology',
      experienceYears: 8,
      rating: 4.8,
      reviewCount: 356,
      consultationFee: 400,
      isOnline: true,
      imageUrl: '',
      availableSlots: ['11:00 AM Today', '4:15 PM Today'],
      location: 'Skin & Glow Clinic, Bandra',
      distanceKm: 2.5,
    ),
    Doctor(
      id: 'doc_003',
      name: 'Dr. Vikramaditya Verma',
      qualification: 'MBBS, MS - Orthopedics',
      specialty: 'Orthopedics',
      experienceYears: 15,
      rating: 4.9,
      reviewCount: 610,
      consultationFee: 600,
      isOnline: false,
      imageUrl: '',
      availableSlots: ['9:00 AM Tomorrow', '11:30 AM Tomorrow'],
      location: 'OrthoCare Center, Powai',
      distanceKm: 3.1,
    ),
    Doctor(
      id: 'doc_004',
      name: 'Dr. Meera Shah',
      qualification: 'MBBS, MD - General Physician',
      specialty: 'General',
      experienceYears: 10,
      rating: 4.7,
      reviewCount: 298,
      consultationFee: 350,
      isOnline: true,
      imageUrl: '',
      availableSlots: ['Available now', '3:00 PM Today'],
      location: 'Sunrise Family Clinic, Malad',
      distanceKm: 0.8,
    ),
  ];

  /// Returns all doctors, sorted by distance (nearest first).
  static List<Doctor> getAllDoctors() {
    final sorted = List<Doctor>.from(_doctors);
    sorted.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return sorted;
  }

  /// Returns doctors filtered by specialty. Pass 'All' (or null) for
  /// every doctor, or 'Online' for only currently-online doctors.
  static List<Doctor> getDoctorsBySpecialty(String? specialty) {
    final all = getAllDoctors();
    if (specialty == null || specialty == 'All') return all;
    if (specialty == 'Online') return all.where((d) => d.isOnline).toList();
    return all.where((d) => d.specialty == specialty).toList();
  }

  static Doctor? getDoctorById(String id) {
    try {
      return _doctors.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }
}