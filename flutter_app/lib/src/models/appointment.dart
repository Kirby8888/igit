class AppointmentService {
  const AppointmentService({
    required this.id,
    required this.name,
    required this.category,
    required this.defaultFee,
  });

  final int id;
  final String name;
  final String category;
  final double defaultFee;

  factory AppointmentService.fromJson(Map<String, dynamic> json) {
    return AppointmentService(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      defaultFee: (json['default_fee'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Appointment {
  const Appointment({
    required this.id,
    required this.appointmentNo,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.formattedTime,
    required this.status,
    required this.procedure,
    required this.notes,
    required this.clinicName,
    required this.dentistName,
    this.dailyQueueNumber,
    this.dailyQueueLabel,
    this.patientInformationRecordRequired = false,
    this.patientInformationRecordMessage,
    this.service,
  });

  final int id;
  final String appointmentNo;
  final String appointmentDate;
  final String appointmentTime;
  final String formattedTime;
  final String status;
  final String? procedure;
  final String? notes;
  final String? clinicName;
  final String? dentistName;
  final int? dailyQueueNumber;
  final String? dailyQueueLabel;
  final bool patientInformationRecordRequired;
  final String? patientInformationRecordMessage;
  final AppointmentService? service;

  factory Appointment.fromJson(Map<String, dynamic> json) {
    try {
      final clinic = json['clinic'] as Map<String, dynamic>?;
      final dentist = json['dentist'] as Map<String, dynamic>?;
      final serviceJson = json['service'] as Map<String, dynamic>?;

      return Appointment(
        id: (json['id'] as num?)?.toInt() ?? 0,
        appointmentNo: json['appointment_no']?.toString() ?? '',
        appointmentDate: json['appointment_date']?.toString() ?? '',
        appointmentTime: json['appointment_time']?.toString() ?? '',
        formattedTime: json['formatted_time']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        procedure: json['procedure']?.toString(),
        notes: json['notes']?.toString(),
        clinicName: clinic?['name']?.toString(),
        dentistName: dentist?['name']?.toString(),
        dailyQueueNumber: (json['daily_queue_number'] as num?)?.toInt(),
        dailyQueueLabel: json['daily_queue_label']?.toString(),
        patientInformationRecordRequired:
            json['patient_information_record_required'] as bool? ?? false,
        patientInformationRecordMessage:
            json['patient_information_record_message']?.toString(),
        service: serviceJson != null
            ? AppointmentService.fromJson(serviceJson)
            : null,
      );
    } catch (e) {
      return const Appointment(
        id: 0,
        appointmentNo: '',
        appointmentDate: '',
        appointmentTime: '',
        formattedTime: '',
        status: 'error',
        procedure: null,
        notes: null,
        clinicName: null,
        dentistName: null,
      );
    }
  }
}
