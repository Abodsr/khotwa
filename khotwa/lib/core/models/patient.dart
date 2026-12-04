
enum Gender { male, female }

/// A person on the doctor's roster (or waiting to join it).
///
/// Connection state is stored on the ConnectionRequest.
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

    return (parts[0].substring(0, 1) +
        parts[1].substring(0, 1))
        .toUpperCase();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nameEn': nameEn,
      'nameAr': nameAr,
      'age': age,
      'gender': gender.name,
      'diagnosisEn': diagnosisEn,
      'diagnosisAr': diagnosisAr,
      'email': email,
      'phone': phone,
    };
  }

  factory Patient.fromMap(
      Map<String, dynamic> map, {
        String? documentId,
      }) {
    return Patient(
      id: map['id'] as String? ?? documentId ?? '',
      nameEn: map['nameEn'] as String? ?? '',
      nameAr: map['nameAr'] as String? ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      gender: Gender.values.firstWhere(
            (value) => value.name == map['gender'],
        orElse: () => Gender.male,
      ),
      diagnosisEn: map['diagnosisEn'] as String? ?? '',
      diagnosisAr: map['diagnosisAr'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
    );
  }
}
