enum Gender { male, female }

/// A person on the doctor's roster (or waiting to join it).
///
/// Connection state is not stored here: it lives on the [ConnectionRequest]
/// that the patient sent, so "connected" always means "an accepted request".
class Patient {
  const Patient({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.age,
    required this.gender,
    required this.diagnosisEn,
    required this.diagnosisAr,
    this.email = '',
    this.phone = '',
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final int age;
  final Gender gender;
  final String diagnosisEn;
  final String diagnosisAr;
  final String email;
  final String phone;

  String get initials {
    final parts = nameEn.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}
