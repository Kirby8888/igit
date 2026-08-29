import 'clinic.dart';

class DoctorProfile {
  const DoctorProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.initials,
    this.phone,
    this.specialization,
    this.licenseNumber,
    this.clinic,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String initials;
  final String? phone;
  final String? specialization;
  final String? licenseNumber;
  final Clinic? clinic;

  factory DoctorProfile.fromJson(Map<String, dynamic> json) {
    final clinicJson = json['clinic'] as Map<String, dynamic>?;

    return DoctorProfile(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? '',
      initials: json['initials'] as String? ?? '',
      phone: json['phone'] as String?,
      specialization: json['specialization'] as String?,
      licenseNumber: json['license_number'] as String?,
      clinic: clinicJson == null ? null : Clinic.fromJson(clinicJson),
    );
  }
}
