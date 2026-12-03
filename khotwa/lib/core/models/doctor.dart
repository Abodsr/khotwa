
/// The doctor account that owns the doctor-side experience.
///
/// The doctor profile is stored in Firestore and shared by both roles.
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

  /// Unique code patients type during registration, e.g. KH-4092.
  final String code;

  /// Two letters used by the avatar.
  String get initials {
    final parts = fullNameEn
        .replaceAll('.', '')
        .split(' ')
        .where((p) => p.isNotEmpty && p.toLowerCase() != 'dr')
        .toList();

    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts[0].substring(0, 1) +
        parts[1].substring(0, 1))
        .toUpperCase();
  }

  /// Normalised form used when a patient submits a code.
  static String normaliseCode(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  bool acceptsCode(String raw) =>
      normaliseCode(raw) == normaliseCode(code);

  // Convert Doctor object to Firestore data.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullNameEn': fullNameEn,
      'fullNameAr': fullNameAr,
      'specialtyEn': specialtyEn,
      'specialtyAr': specialtyAr,
      'clinicEn': clinicEn,
      'clinicAr': clinicAr,
      'email': email,
      'licenseId': licenseId,
      'code': code,
    };
  }

  // Create Doctor object from Firestore data.
  factory Doctor.fromMap(Map<String, dynamic> map) {
    return Doctor(
      id: map['id'] as String,
      fullNameEn: map['fullNameEn'] as String? ?? '',
      fullNameAr: map['fullNameAr'] as String? ?? '',
      specialtyEn: map['specialtyEn'] as String? ?? '',
      specialtyAr: map['specialtyAr'] as String? ?? '',
      clinicEn: map['clinicEn'] as String? ?? '',
      clinicAr: map['clinicAr'] as String? ?? '',
      email: map['email'] as String? ?? '',
      licenseId: map['licenseId'] as String? ?? '',
      code: map['code'] as String? ?? '',
    );
  }
}
