import 'doctor_appointment.dart';
import 'doctor_profile.dart';
import 'doctor_treatment.dart';

class DoctorDashboardData {
  const DoctorDashboardData({
    required this.doctor,
    required this.todayAppointmentsCount,
    required this.upcomingAppointmentsCount,
    required this.completedTreatmentsCount,
    required this.uniquePatientsCount,
    required this.todayAppointments,
    required this.upcomingAppointments,
    required this.recentTreatments,
    required this.statusBreakdown,
    required this.activityLabels,
    required this.activityData,
  });

  final DoctorProfile doctor;
  final int todayAppointmentsCount;
  final int upcomingAppointmentsCount;
  final int completedTreatmentsCount;
  final int uniquePatientsCount;
  final List<DoctorAppointment> todayAppointments;
  final List<DoctorAppointment> upcomingAppointments;
  final List<DoctorTreatment> recentTreatments;
  final Map<String, int> statusBreakdown;
  final List<String> activityLabels;
  final List<int> activityData;

  factory DoctorDashboardData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>? ?? const {};
    final activity = json['activity'] as Map<String, dynamic>? ?? const {};
    final statusBreakdownJson =
        json['status_breakdown'] as Map<String, dynamic>? ?? const {};

    return DoctorDashboardData(
      doctor: DoctorProfile.fromJson(json['doctor'] as Map<String, dynamic>),
      todayAppointmentsCount:
          (stats['today_appointments'] as num? ?? 0).toInt(),
      upcomingAppointmentsCount:
          (stats['upcoming_appointments'] as num? ?? 0).toInt(),
      completedTreatmentsCount:
          (stats['completed_treatments'] as num? ?? 0).toInt(),
      uniquePatientsCount: (stats['unique_patients'] as num? ?? 0).toInt(),
      todayAppointments:
          ((json['today_appointments'] as List<dynamic>? ?? const [])
              .map((item) =>
                  DoctorAppointment.fromJson(item as Map<String, dynamic>))
              .toList()),
      upcomingAppointments:
          ((json['upcoming_appointments'] as List<dynamic>? ?? const [])
              .map((item) =>
                  DoctorAppointment.fromJson(item as Map<String, dynamic>))
              .toList()),
      recentTreatments: ((json['recent_treatments'] as List<dynamic>? ??
              const [])
          .map((item) => DoctorTreatment.fromJson(item as Map<String, dynamic>))
          .toList()),
      statusBreakdown: statusBreakdownJson.map(
        (key, value) => MapEntry(key, (value as num? ?? 0).toInt()),
      ),
      activityLabels: (activity['labels'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      activityData: (activity['data'] as List<dynamic>? ?? const [])
          .map((item) => (item as num? ?? 0).toInt())
          .toList(),
    );
  }
}
