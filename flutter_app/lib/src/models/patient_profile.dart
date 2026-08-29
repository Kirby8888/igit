import 'clinic.dart';

class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.patientId,
    required this.clinicId,
    required this.fullName,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.dateOfBirth,
    required this.age,
    this.middleName,
    this.address,
    this.city,
    this.occupation,
    this.civilStatus,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.referredBy,
    this.canBookAppointments = false,
    this.missingRequiredBookingFields = const [],
    this.dentalChartPatientRecord,
    this.clinic,
  });

  final int id;
  final String patientId;
  final int? clinicId;
  final String fullName;
  final String firstName;
  final String lastName;
  final String? middleName;
  final String? email;
  final String phone;
  final String gender;
  final String dateOfBirth;
  final int age;
  final String? address;
  final String? city;
  final String? occupation;
  final String? civilStatus;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? referredBy;
  final bool canBookAppointments;
  final List<String> missingRequiredBookingFields;
  final DentalChartPatientRecord? dentalChartPatientRecord;
  final Clinic? clinic;

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    final clinicJson = _readMap(json, const ['clinic']);
    final chartJson = _readMap(json, const [
      'dental_chart_patient_record',
      'dentalChartPatientRecord',
      'dental_chart',
      'dentalChart',
      'patient_record',
      'patientRecord',
      'chart',
      'record',
    ]);
    final firstName = _readString(json, const [
      'first_name',
      'firstName',
      'given_name',
      'givenName',
    ]);
    final lastName = _readString(json, const [
      'last_name',
      'lastName',
      'surname',
      'family_name',
      'familyName',
    ]);
    final fullName = _readString(json, const [
          'full_name',
          'fullName',
          'name',
          'display_name',
          'displayName',
        ]) ??
        _joinName(firstName, lastName);
    final splitName = _splitName(fullName);

    return PatientProfile(
      id: _readInt(json, const ['id']) ?? 0,
      patientId:
          _readString(json, const ['patient_id', 'patientId', 'patient_no']) ??
              '',
      clinicId: _readInt(json, const ['clinic_id', 'clinicId']),
      fullName: fullName ?? '',
      firstName: firstName ?? splitName.firstName ?? '',
      lastName: lastName ?? splitName.lastName ?? '',
      middleName: _readString(json, const ['middle_name', 'middleName']),
      email:
          _readString(json, const ['email', 'email_address', 'emailAddress']),
      phone: _readString(json, const [
            'phone',
            'phone_number',
            'phoneNumber',
            'mobile',
            'mobile_number',
            'mobileNumber',
            'cellphone',
          ]) ??
          '',
      gender: _readString(json, const ['gender', 'sex']) ?? '',
      dateOfBirth: _readString(json, const [
            'date_of_birth',
            'dateOfBirth',
            'birth_date',
            'birthDate',
            'dob',
          ]) ??
          '',
      age: _readInt(json, const ['age']) ?? 0,
      address: _readString(json, const [
        'address',
        'home_address',
        'homeAddress',
        'street_address',
        'streetAddress',
      ]),
      city: _readString(json, const ['city']),
      occupation: _readString(json, const ['occupation']),
      civilStatus: _readString(json, const ['civil_status', 'civilStatus']),
      emergencyContactName: _readString(json, const [
        'emergency_contact_name',
        'emergencyContactName',
        'emergency_name',
        'emergencyName',
      ]),
      emergencyContactPhone: _readString(json, const [
        'emergency_contact_phone',
        'emergencyContactPhone',
        'emergency_phone',
        'emergencyPhone',
      ]),
      referredBy: _readString(json, const ['referred_by', 'referredBy']),
      canBookAppointments: _readBool(
        json,
        const ['can_book_appointments', 'canBookAppointments'],
      ),
      missingRequiredBookingFields: (_readList(json, const [
                'missing_required_booking_fields',
                'missingRequiredBookingFields',
              ]) ??
              const [])
          .map((item) => item.toString())
          .toList(),
      dentalChartPatientRecord: chartJson == null
          ? null
          : DentalChartPatientRecord.fromJson(chartJson),
      clinic: clinicJson == null ? null : Clinic.fromJson(clinicJson),
    );
  }
}

class DentalChartPatientRecord {
  const DentalChartPatientRecord({
    this.previousDentist,
    this.lastDentalVisit,
    this.physicianName,
    this.physicianSpecialty,
    this.physicianOffice,
    this.physicianPhone,
    this.bleedingTime,
    this.bloodType,
    this.bloodPressure,
  });

  final String? previousDentist;
  final String? lastDentalVisit;
  final String? physicianName;
  final String? physicianSpecialty;
  final String? physicianOffice;
  final String? physicianPhone;
  final String? bleedingTime;
  final String? bloodType;
  final String? bloodPressure;

  bool get hasAnyValue {
    return [
      previousDentist,
      lastDentalVisit,
      physicianName,
      physicianSpecialty,
      physicianOffice,
      physicianPhone,
      bleedingTime,
      bloodType,
      bloodPressure,
    ].any((value) => value != null && value.trim().isNotEmpty);
  }

  factory DentalChartPatientRecord.fromJson(Map<String, dynamic> json) {
    return DentalChartPatientRecord(
      previousDentist: _readString(
        json,
        const ['previous_dentist', 'previousDentist'],
      ),
      lastDentalVisit: _readString(
        json,
        const ['last_dental_visit', 'lastDentalVisit'],
      ),
      physicianName: _readString(
        json,
        const ['physician_name', 'physicianName'],
      ),
      physicianSpecialty: _readString(
        json,
        const ['physician_specialty', 'physicianSpecialty'],
      ),
      physicianOffice: _readString(
        json,
        const [
          'physician_office',
          'physicianOffice',
          'physician_office_address',
          'physicianOfficeAddress',
        ],
      ),
      physicianPhone: _readString(
        json,
        const ['physician_phone', 'physicianPhone'],
      ),
      bleedingTime: _readString(
        json,
        const ['bleeding_time', 'bleedingTime'],
      ),
      bloodType: _readString(json, const ['blood_type', 'bloodType']),
      bloodPressure:
          _readString(json, const ['blood_pressure', 'bloodPressure']),
    );
  }
}

Map<String, dynamic>? _readMap(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
  }

  return null;
}

List<dynamic>? _readList(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is List) {
      return value;
    }
  }

  return null;
}

String? _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    final text = value?.toString().trim();
    if (text != null && text.isNotEmpty) {
      return text;
    }
  }

  return null;
}

int? _readInt(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed != null) return parsed;
  }

  return null;
}

bool _readBool(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is bool) return value;
    if (value is num) return value != 0;

    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
      return true;
    }
  }

  return false;
}

String? _joinName(String? firstName, String? lastName) {
  final parts = [firstName, lastName]
      .whereType<String>()
      .where((part) => part.trim().isNotEmpty)
      .toList();

  return parts.isEmpty ? null : parts.join(' ');
}

({String? firstName, String? lastName}) _splitName(String? fullName) {
  final normalized = fullName?.trim();
  if (normalized == null || normalized.isEmpty) {
    return (firstName: null, lastName: null);
  }

  final parts = normalized.split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return (firstName: parts.first, lastName: null);
  }

  return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
}
