/// ─────────────────────────────────────────────────────────────────────────
/// HOSPITAL MODEL
/// Represents a single hospital's emergency info — used on the Nearby
/// Hospitals screen and its embedded Google Map.
/// ─────────────────────────────────────────────────────────────────────────
class Hospital {
  final String id;
  final String name;
  final String area; // 'Mohali', 'Chandigarh', 'Kharar'
  final String address;
  final double distanceKm;
  final String emergencyContact;
  final String status; // e.g. "24/7 ER Available"
  final bool erOpen;
  final double rating;
  final double lat;
  final double lng;

  const Hospital({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.distanceKm,
    required this.emergencyContact,
    required this.status,
    required this.erOpen,
    required this.rating,
    required this.lat,
    required this.lng,
  });
}

/// ─────────────────────────────────────────────────────────────────────────
/// HOSPITAL REPOSITORY
/// Mock data source standing in for a real backend/Places API. Swap the
/// TODO'd method body for a real fetch (e.g. Google Places API "hospital"
/// search near the user's live location) when ready.
/// ─────────────────────────────────────────────────────────────────────────
class HospitalRepository {
  // TODO: replace this hardcoded list with a real geolocation + hospital
  // directory API call (e.g. Google Places API, filtered by the user's
  // current location via the `geolocator` package).
  static const List<Hospital> _hospitals = [
    Hospital(
      id: 'hosp_001',
      name: 'Fortis Hospital Mohali',
      area: 'Mohali',
      address: 'Sector 62, Mohali',
      distanceKm: 1.2,
      emergencyContact: '+91 172 469 2222',
      status: '24/7 ER Available',
      erOpen: true,
      rating: 4.5,
      lat: 30.6932,
      lng: 76.7360,
    ),
    Hospital(
      id: 'hosp_002',
      name: 'Max Super Speciality Hospital',
      area: 'Mohali',
      address: 'Phase 6, Mohali',
      distanceKm: 4.3,
      emergencyContact: '+91 172 521 2000',
      status: '24/7 ER Available',
      erOpen: true,
      rating: 4.4,
      lat: 30.7303,
      lng: 76.7212,
    ),
    Hospital(
      id: 'hosp_003',
      name: 'PGIMER',
      area: 'Chandigarh',
      address: 'Sector 12, Chandigarh',
      distanceKm: 8.6,
      emergencyContact: '+91 172 274 7585',
      status: 'Premier Referral / ER Available',
      erOpen: true,
      rating: 4.7,
      lat: 30.7648,
      lng: 76.7766,
    ),
    Hospital(
      id: 'hosp_004',
      name: 'Civil Hospital Kharar',
      area: 'Kharar',
      address: 'Dhandli Rd, Kharar',
      distanceKm: 10.2,
      emergencyContact: '0160 228 0222',
      status: 'Govt. Hospital',
      erOpen: false,
      rating: 3.8,
      lat: 30.7482,
      lng: 76.6414,
    ),
    Hospital(
      id: 'hosp_005',
      name: 'GMCH',
      area: 'Chandigarh',
      address: 'Sector 32, Chandigarh',
      distanceKm: 7.1,
      emergencyContact: '+91 172 260 8817',
      status: '24/7 ER Available',
      erOpen: true,
      rating: 4.3,
      lat: 30.7068,
      lng: 76.7725,
    ),
  ];

  /// Returns all hospitals, sorted by distance (nearest first).
  static List<Hospital> getAllHospitals() {
    final sorted = List<Hospital>.from(_hospitals);
    sorted.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return sorted;
  }

  /// Returns hospitals filtered by area. Pass 'All' (or null) for every
  /// hospital.
  static List<Hospital> getHospitalsByArea(String? area) {
    final all = getAllHospitals();
    if (area == null || area == 'All') return all;
    return all.where((h) => h.area == area).toList();
  }
}