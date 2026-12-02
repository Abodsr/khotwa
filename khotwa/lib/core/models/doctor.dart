/// The doctor account that owns the doctor-side experience.
///
/// The doctor is seeded in [KhotwaStore] and shared by both roles: the patient
/// side reads [code] / [fullNameEn] to validate a connection request, and the
/// doctor side renders the code card and the profile header from the same data.
class Doctor {
  const Doctor({
    required this.id,
    required this.fullNameEn,
    required this.fullNameAr,
    required this.specialtyEn,
    required this.specialtyAr,
    required this.clinicEn,
    required this.clinicAr,
    required this.email,
    required this.licenseId,
    required this.code,
  });

  final String id;
  final String fullNameEn;
  final String fullNameAr;
  final String specialtyEn;
  final String specialtyAr;
  final String clinicEn;
  final String clinicAr;
  final String email;
  final String licenseId;

  /// Unique code patients type during registration, e.g. `KH-4092`.
  final String code;

  /// Two letters used by the avatar, e.g. `TM` for "Dr. Tarek El-Mansoury".
  String get initials {
    final parts = fullNameEn
        .replaceAll('.', '')
        .split(' ')
        .where((p) => p.isNotEmpty && p.toLowerCase() != 'dr')
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  /// Normalised form used when a patient submits a code: case and spaces are
  /// forgiving so "kh 4092" still connects.
  static String normaliseCode(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  bool acceptsCode(String raw) =>
      normaliseCode(raw) == normaliseCode(code);
}
