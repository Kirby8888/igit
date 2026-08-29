import 'package:flutter/foundation.dart';

import '../models/doctor_appointment.dart';
import '../models/doctor_dashboard_data.dart';
import '../models/doctor_intraoral_examination.dart';
import '../models/doctor_profile.dart';
import '../models/doctor_treatment.dart';
import '../models/patient_profile.dart';
import 'api_client.dart';

class DoctorAuthResult {
  const DoctorAuthResult({
    required this.token,
    required this.doctor,
  });

  final String token;
  final DoctorProfile doctor;
}

class DoctorApiService {
  DoctorApiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<DoctorAuthResult> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.post('/doctor/login', body: {
      'email': email,
      'password': password,
      'device_name': 'doctor-flutter-mobile',
    });

    return DoctorAuthResult(
      token: json['token'] as String,
      doctor: DoctorProfile.fromJson(json['doctor'] as Map<String, dynamic>),
    );
  }

  Future<void> logout(String token) async {
    await _client.post('/doctor/logout', token: token);
  }

  Future<DoctorProfile> fetchMe(String token) async {
    final json = await _client.get('/doctor/me', token: token);
    return DoctorProfile.fromJson(json['doctor'] as Map<String, dynamic>);
  }

  Future<DoctorDashboardData> fetchDashboard(String token) async {
    final json = await _client.get('/doctor/dashboard', token: token);
    return DoctorDashboardData.fromJson(json);
  }

  Future<List<DoctorAppointment>> fetchAppointments(String token) async {
    final json = await _client.get('/doctor/appointments', token: token);
    final items = json['appointments'] as List<dynamic>? ?? const [];
    return items
        .map((item) => DoctorAppointment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<DoctorAppointment> updateAppointmentStatus({
    required String token,
    required int appointmentId,
    required String status,
  }) async {
    final json = await _client.patch(
      '/doctor/appointments/$appointmentId/status',
      token: token,
      body: {'status': status},
    );

    return DoctorAppointment.fromJson(
        json['appointment'] as Map<String, dynamic>);
  }

  Future<List<DoctorTreatment>> fetchAppointmentTreatments({
    required String token,
    required int appointmentId,
  }) async {
    final json = await _client.get(
      '/doctor/appointments/$appointmentId/treatments',
      token: token,
    );
    final items = json['treatments'] as List<dynamic>? ?? const [];
    return items
        .map((item) => DoctorTreatment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateAppointmentStatusIfTreatmentsCompleted({
    required String token,
    required int appointmentId,
  }) async {
    try {
      // Fetch all treatments for this appointment
      final json = await _client.get(
        '/doctor/appointments/$appointmentId/treatments',
        token: token,
      );
      
      final treatmentsJson = json['treatments'] as List<dynamic>? ?? [];
      final treatments = treatmentsJson
          .map((t) => DoctorTreatment.fromJson(t as Map<String, dynamic>))
          .toList();
      
      // Check if all treatments are completed
      final allCompleted = treatments.every((treatment) => 
          treatment.status.toLowerCase() == 'completed');
      
      // If all treatments are completed, update appointment status
      if (allCompleted && treatments.isNotEmpty) {
        await updateAppointmentStatus(
          token: token,
          appointmentId: appointmentId,
          status: 'completed',
        );
      }
    } catch (e) {
      // If we can't check treatments, don't fail the treatment creation
      // Log the error for debugging purposes
      debugPrint('Failed to check treatment completion status: $e');
    }
  }

  Future<PatientProfile> fetchPatientDentalChart({
    required String token,
    required int patientId,
  }) async {
    final json = await _client.get(
      '/doctor/patients/$patientId/dental-chart',
      token: token,
    );
    return _patientFromJson(json);
  }

  Future<DoctorIntraoralExamination?> fetchIntraoralExamination({
    required String token,
    required int patientId,
  }) async {
    try {
      final json = await _client.get(
        '/doctor/patients/$patientId/dental-chart',
        token: token,
      );
      final exam = _intraoralFromJson(json);
      return exam?.hasAnyValue == true ? exam : null;
    } on ApiException catch (error) {
      if (_isMissingRoute(error)) return null;
      rethrow;
    }
  }

  Future<void> createIntraoralExamination({
    required String token,
    required int patientId,
    int? appointmentId,
    int? examinationId,
    required Map<String, dynamic> payload,
  }) async {
    final intraoralPayload = {
      if (examinationId != null && examinationId > 0) 'id': examinationId,
      if (examinationId != null && examinationId > 0)
        'intraoral_examination_id': examinationId,
      'patient_id': patientId,
      if (appointmentId != null) 'appointment_id': appointmentId,
      ...payload,
    };
    final body = {
      'patient_id': patientId,
      if (appointmentId != null) 'appointment_id': appointmentId,
      'intraoral_examination': intraoralPayload,
      'dental_chart': {
        'intraoral_examination': intraoralPayload,
        'tooth_chart': payload['tooth_chart'],
        'tooth_conditions': payload['tooth_conditions'],
      },
      ...intraoralPayload,
    };

    await _client.put(
      '/doctor/patients/$patientId/dental-chart',
      token: token,
      body: body,
    );
  }

  Future<DoctorTreatment> createTreatment({
    required String token,
    required int patientId,
    int? appointmentId,
    required Map<String, dynamic> payload,
  }) async {
    final json = await _client.post('/doctor/treatments', token: token, body: {
      'patient_id': patientId,
      if (appointmentId != null) 'appointment_id': appointmentId,
      ...payload,
    });

    final treatment = json['treatment'] ?? json['data'] ?? json;
    final createdTreatment = DoctorTreatment.fromJson(treatment as Map<String, dynamic>);

    // Check if treatment is marked as completed and update appointment status if needed
    if (appointmentId != null && 
        (payload['status'] as String? ?? '').toLowerCase() == 'completed') {
      await updateAppointmentStatusIfTreatmentsCompleted(
        token: token,
        appointmentId: appointmentId,
      );
    }

    return createdTreatment;
  }

  Future<DoctorTreatment> updateTreatment({
    required String token,
    required int treatmentId,
    required Map<String, dynamic> payload,
  }) async {
    final json = await _client.patch('/doctor/treatments/$treatmentId', token: token, body: payload);

    final treatment = json['treatment'] ?? json['data'] ?? json;
    final updatedTreatment = DoctorTreatment.fromJson(treatment as Map<String, dynamic>);

    // Check if treatment is marked as completed and update appointment status if needed
    if ((payload['status'] as String? ?? '').toLowerCase() == 'completed') {
      // Get the appointment ID from the updated treatment
      // Note: This assumes the treatment response includes appointment_id
      // If not, we might need to fetch the treatment details separately
      final appointmentId = _extractAppointmentIdFromTreatment(treatment);
      if (appointmentId != null) {
        await updateAppointmentStatusIfTreatmentsCompleted(
          token: token,
          appointmentId: appointmentId,
        );
      }
    }

    return updatedTreatment;
  }

  int? _extractAppointmentIdFromTreatment(Map<String, dynamic> treatmentJson) {
    // Try to extract appointment ID from various possible fields
    return (treatmentJson['appointment_id'] as num?)?.toInt() ??
           (treatmentJson['appointmentId'] as num?)?.toInt();
  }

  Future<List<Map<String, dynamic>>> fetchServices(String token) async {
    final json = await _client.get('/doctor/services', token: token);
    final items = json['services'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<DoctorProfile> updateProfile(
      String token, Map<String, dynamic> payload) async {
    final json =
        await _client.put('/doctor/profile', token: token, body: payload);
    return DoctorProfile.fromJson(json['doctor'] as Map<String, dynamic>);
  }

  PatientProfile _patientFromJson(Map<String, dynamic> json) {
    final patient = json['patient'] ?? json['data'] ?? json;
    return PatientProfile.fromJson(patient as Map<String, dynamic>);
  }

  DoctorIntraoralExamination? _intraoralFromJson(Map<String, dynamic> json) {
    final patient = json['patient'] is Map
        ? Map<String, dynamic>.from(json['patient'] as Map)
        : null;
    final nestedChart = json['dental_chart'] ??
        json['dentalChart'] ??
        json['dental_chart_patient_record'] ??
        json['dentalChartPatientRecord'] ??
        patient?['dental_chart'] ??
        patient?['dentalChart'] ??
        patient?['dental_chart_patient_record'] ??
        patient?['dentalChartPatientRecord'];
    final chart = nestedChart is Map
        ? Map<String, dynamic>.from(nestedChart)
        : <String, dynamic>{};
    final record = json['intraoral_examination'] ??
        json['intraoralExamination'] ??
        json['examination'] ??
        chart['intraoral_examination'] ??
        chart['intraoralExamination'] ??
        chart['examination'] ??
        json['record'] ??
        json['data'] ??
        (chart.isEmpty ? json : chart);

    if (record is List) {
      if (record.isEmpty) return null;
      return DoctorIntraoralExamination.fromJson(
        record.first as Map<String, dynamic>,
      );
    }

    return DoctorIntraoralExamination.fromJson(record as Map<String, dynamic>);
  }

  bool _isMissingRoute(ApiException error) =>
      error.statusCode == 404 || error.statusCode == 405;
}
