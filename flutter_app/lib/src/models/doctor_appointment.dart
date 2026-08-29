import 'patient_profile.dart';

class DoctorAppointment {
  const DoctorAppointment({
    required this.id,
    required this.appointmentNo,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.formattedTime,
    required this.status,
    this.procedure,
    this.notes,
    this.patientName,
    this.patientId,
    this.patientDatabaseId,
    this.patientPhone,
    this.patientProfile,
    this.clinicName,
  });

  final int id;
  final String appointmentNo;
  final String appointmentDate;
  final String appointmentTime;
  final String formattedTime;
  final String status;
  final String? procedure;
  final String? notes;
  final String? patientName;
  final String? patientId;
  final int? patientDatabaseId;
  final String? patientPhone;
  final PatientProfile? patientProfile;
  final String? clinicName;

  factory DoctorAppointment.fromJson(Map<String, dynamic> json) {
    final rawPatient = _readMap(json, const ['patient']);
    final rootChart = _readMap(json, const [
      'dental_chart_patient_record',
      'dentalChartPatientRecord',
      'dental_chart',
      'dentalChart',
      'patient_record',
      'patientRecord',
      'chart',
      'record',
    ]);
    final patient = rawPatient == null
        ? null
        : <String, dynamic>{
            ...rawPatient,
            if (rootChart != null &&
                !_hasAnyKey(rawPatient, const [
                  'dental_chart_patient_record',
                  'dentalChartPatientRecord',
                  'dental_chart',
                  'dentalChart',
                  'patient_record',
                  'patientRecord',
                  'chart',
                  'record',
                ]))
              'dental_chart_patient_record': rootChart,
          };
    final clinic = json['clinic'] as Map<String, dynamic>?;
    final patientProfile =
        patient == null ? null : PatientProfile.fromJson(patient);
    final patientName = _firstText([
      patient?['full_name'],
      patient?['name'],
      patientProfile?.fullName,
      _joinName(patient?['first_name'], patient?['last_name']),
    ]);

    return DoctorAppointment(
      id: _readInt(json['id']) ?? 0,
      appointmentNo: json['appointment_no'] as String? ?? '',
      appointmentDate: json['appointment_date'] as String? ?? '',
      appointmentTime: json['appointment_time'] as String? ?? '',
      formattedTime: json['formatted_time'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      procedure: json['procedure'] as String?,
      notes: json['notes'] as String?,
      patientName: patientName,
      patientId: _firstText([
        patient?['patient_id'],
        patient?['patientId'],
        patientProfile?.patientId
      ]),
      patientDatabaseId: _readInt(patient?['id']),
      patientPhone: _firstText([patient?['phone'], patientProfile?.phone]),
      patientProfile: patientProfile,
      clinicName: clinic?['name'] as String?,
    );
  }
}

int? _readInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

String? _firstText(List<Object?> values) {
  for (final value in values) {
    final text = value?.toString().trim();
    if (text != null && text.isNotEmpty) {
      return text;
    }
  }

  return null;
}

String? _joinName(Object? firstName, Object? lastName) {
  final parts = [
    firstName?.toString().trim(),
    lastName?.toString().trim(),
  ].whereType<String>().where((part) => part.isNotEmpty).toList();

  return parts.isEmpty ? null : parts.join(' ');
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

bool _hasAnyKey(Map<String, dynamic> json, List<String> keys) {
  return keys.any(json.containsKey);
}
