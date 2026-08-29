class DoctorTreatment {
  const DoctorTreatment({
    required this.id,
    required this.treatmentDate,
    required this.status,
    required this.fee,
    this.procedure,
    this.diagnosis,
    this.notes,
    this.patientName,
    this.patientId,
    this.toothNumbers = const [],
  });

  final int id;
  final String treatmentDate;
  final String status;
  final double fee;
  final String? procedure;
  final String? diagnosis;
  final String? notes;
  final String? patientName;
  final String? patientId;
  final List<String> toothNumbers;

  factory DoctorTreatment.fromJson(Map<String, dynamic> json) {
    final patient = json['patient'] as Map<String, dynamic>?;

    return DoctorTreatment(
      id: _readInt(json['id']) ?? 0,
      treatmentDate: json['treatment_date'] as String? ?? '',
      status: json['status'] as String? ?? '',
      fee: (json['fee'] as num? ?? 0).toDouble(),
      procedure: json['procedure'] as String?,
      diagnosis: json['diagnosis'] as String?,
      notes: json['notes'] as String?,
      patientName: _firstText([patient?['full_name'], patient?['name']]),
      patientId: _firstText([patient?['patient_id'], patient?['patientId']]),
      toothNumbers: (json['tooth_numbers'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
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
