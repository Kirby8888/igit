import 'appointment.dart';
import 'patient_profile.dart';

class DashboardData {
  const DashboardData({
    required this.patient,
    required this.totalVisits,
    required this.pendingBills,
    required this.upcomingCount,
    required this.upcomingAppointments,
    required this.recentAppointments,
  });

  final PatientProfile patient;
  final int totalVisits;
  final double pendingBills;
  final int upcomingCount;
  final List<Appointment> upcomingAppointments;
  final List<Appointment> recentAppointments;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>? ?? const {};

    return DashboardData(
      patient: PatientProfile.fromJson(json['patient'] as Map<String, dynamic>),
      totalVisits: (stats['total_visits'] as num? ?? 0).toInt(),
      pendingBills: (stats['pending_bills'] as num? ?? 0).toDouble(),
      upcomingCount: (stats['upcoming_appointments'] as num? ?? 0).toInt(),
      upcomingAppointments:
          ((json['upcoming_appointments'] as List<dynamic>? ?? const [])
              .map((item) => Appointment.fromJson(item as Map<String, dynamic>))
              .toList()),
      recentAppointments:
          ((json['recent_appointments'] as List<dynamic>? ?? const [])
              .map((item) => Appointment.fromJson(item as Map<String, dynamic>))
              .toList()),
    );
  }
}
