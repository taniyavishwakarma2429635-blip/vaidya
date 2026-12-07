/// ─────────────────────────────────────────────────────────────────────────
/// PRESCRIPTION MEDICINE
/// A single medicine entry extracted from a prescription photo by Gemini
/// Vision OCR. `alarmEnabled` is local UI state (not from the AI) — it
/// controls whether daily reminder notifications are scheduled for this
/// medicine.
/// ─────────────────────────────────────────────────────────────────────────
class PrescriptionMedicine {
  final String medicineName;
  final String dosageTiming; // e.g. "Morning & Night" or "1-0-1"
  final int durationDays;
  final String foodRelation; // "Before Meal" or "After Meal"
  bool alarmEnabled;

  PrescriptionMedicine({
    required this.medicineName,
    required this.dosageTiming,
    required this.durationDays,
    required this.foodRelation,
    this.alarmEnabled = false,
  });

  /// Builds one from a decoded JSON map, tolerating missing/oddly-typed
  /// fields (Gemini's output is text-generated, not a strict schema, so
  /// defensive parsing avoids the whole scan failing over one bad field).
  factory PrescriptionMedicine.fromJson(Map<String, dynamic> json) {
    return PrescriptionMedicine(
      medicineName: (json['medicine_name'] ?? 'Unknown medicine').toString(),
      dosageTiming: (json['dosage_timing'] ?? 'As directed').toString(),
      durationDays: int.tryParse(json['duration_days']?.toString() ?? '') ?? 0,
      foodRelation: (json['food_relation'] ?? 'As directed').toString(),
    );
  }
}