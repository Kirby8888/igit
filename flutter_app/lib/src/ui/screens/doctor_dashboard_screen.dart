import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/doctor_appointment.dart';
import '../../models/doctor_dashboard_data.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';
import '../widgets/status_chip.dart';
import 'doctor_patient_chart_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key, required this.authStore});

  final DoctorAuthStore authStore;

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  late Future<DoctorDashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadDashboard();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadDashboard();
    });
    try {
      await _future;
    } catch (_) {}
  }

  Future<DoctorDashboardData> _loadDashboard() {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      return Future.error(
          ApiException('Your session expired. Please log in again.'));
    }

    return widget.authStore.api.fetchDashboard(token);
  }

  Future<void> _openDentalChart(DoctorAppointment appointment) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DoctorPatientChartScreen(
          authStore: widget.authStore,
          appointment: appointment,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Dashboard'),
        actions: [
          IconButton(
            onPressed: widget.authStore.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<DoctorDashboardData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final message = snapshot.error is ApiException
                  ? (snapshot.error as ApiException).message
                  : 'Unable to load the doctor dashboard.';

              return ListView(
                padding: const EdgeInsets.all(24),
                children: [Text(message)],
              );
            }

            final data = snapshot.data;
            if (data == null) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [Text('Unable to load the doctor dashboard.')],
              );
            }

            final currency =
                NumberFormat.currency(locale: 'en_PH', symbol: 'PHP ');
            final columns = MediaQuery.of(context).size.width > 700 ? 4 : 2;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(1),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0x1A0A6B5E), Color(0x14C8963E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Dentist Workspace',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.blue.shade800,
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Welcome back, Dr. ${_firstName(data.doctor.name)}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Here\'s your live chairside overview for ${DateFormat('EEEE, MMMM d').format(DateTime.now())}. Track today\'s schedule, follow upcoming bookings, and keep recent treatment work in one place.',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.muted,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.14,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _StatCard(
                      label: 'Appointments Today',
                      value: '${data.todayAppointmentsCount}',
                      tag: 'Today',
                      tone: _StatTone.green,
                      icon: Icons.calendar_today,
                    ),
                    _StatCard(
                      label: 'Upcoming Visits',
                      value: '${data.upcomingAppointmentsCount}',
                      tag: 'Queued',
                      tone: _StatTone.gold,
                      icon: Icons.hourglass_bottom,
                    ),
                    _StatCard(
                      label: 'Treatments Logged',
                      value: '${data.completedTreatmentsCount}',
                      tag: 'This Month',
                      tone: _StatTone.green,
                      icon: Icons.medical_services,
                    ),
                    _StatCard(
                      label: 'Patients Handled',
                      value: '${data.uniquePatientsCount}',
                      tag: 'Overall',
                      tone: _StatTone.red,
                      icon: Icons.groups_2_outlined,
                    ),
                  ],
                ),
                if (data.statusBreakdown.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _StatusBreakdownCard(breakdown: data.statusBreakdown),
                ],
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Today\'s Schedule',
                  child: Column(
                    children: data.todayAppointments.isEmpty
                        ? const [Text('No appointments scheduled for today.')]
                        : data.todayAppointments
                            .map(
                              (appointment) => _DataRowCard(
                                title: appointment.patientName ?? 'Patient',
                                subtitle: appointment.procedure ??
                                    'General consultation',
                                leadingLabel: appointment.formattedTime,
                                trailing: StatusChip(appointment.status),
                                onTap: () => _openDentalChart(appointment),
                              ),
                            )
                            .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Upcoming Appointments',
                  child: Column(
                    children: data.upcomingAppointments.isEmpty
                        ? const [Text('No upcoming appointments right now.')]
                        : data.upcomingAppointments
                            .map(
                              (appointment) => _DataRowCard(
                                title: appointment.patientName ?? 'Patient',
                                subtitle: appointment.procedure ??
                                    'General consultation',
                                leadingLabel: DateFormat('MMM d').format(
                                    DateTime.parse(
                                        appointment.appointmentDate)),
                                meta: appointment.formattedTime,
                                trailing: StatusChip(appointment.status),
                                onTap: () => _openDentalChart(appointment),
                              ),
                            )
                            .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Recent Treatments',
                  child: Column(
                    children: data.recentTreatments.isEmpty
                        ? const [Text('No recent treatments logged yet.')]
                        : data.recentTreatments
                            .map(
                              (treatment) => _DataRowCard(
                                title: treatment.patientName ?? 'Patient',
                                subtitle: treatment.procedure ?? 'Treatment',
                                leadingLabel: DateFormat('MMM d').format(
                                    DateTime.parse(treatment.treatmentDate)),
                                meta: currency.format(treatment.fee),
                                trailing: Text(
                                  treatment.status.toUpperCase(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppTheme.teal,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({required this.breakdown});

  final Map<String, int> breakdown;

  static const _labels = {
    'pending': 'Pending',
    'confirmed': 'Confirmed',
    'in_progress': 'In Progress',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
    'no_show': 'No Show',
  };

  static const _colors = {
    'pending': Color(0xFFD4A843),
    'confirmed': Color(0xFF2563EB),
    'in_progress': Color(0xFF7C3AED),
    'completed': Color(0xFF059669),
    'cancelled': Color(0xFF6B7280),
    'no_show': Color(0xFFE53E3E),
  };

  @override
  Widget build(BuildContext context) {
    final keys = _labels.keys.where((k) => breakdown.containsKey(k)).toList();
    final total = keys.fold<int>(0, (sum, k) => sum + (breakdown[k] ?? 0));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Appointment Status Breakdown',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '$total total appointments',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final key in keys)
                _StatusChip(
                  label: _labels[key] ?? key,
                  count: breakdown[key] ?? 0,
                  color: _colors[key] ?? AppTheme.muted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

enum _StatTone { green, gold, red }

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.tag,
    required this.tone,
    required this.icon,
  });

  final String label;
  final String value;
  final String tag;
  final _StatTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final iconBg = switch (tone) {
      _StatTone.green => const Color(0xFFECFDF5),
      _StatTone.gold => const Color(0xFFFDF6E8),
      _StatTone.red => const Color(0xFFFEF2F2),
    };
    final iconColor = switch (tone) {
      _StatTone.green => const Color(0xFF059669),
      _StatTone.gold => const Color(0xFFD4A843),
      _StatTone.red => const Color(0xFFE53E3E),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
        ],
      ),
    );
  }
}

class _DataRowCard extends StatelessWidget {
  const _DataRowCard({
    required this.title,
    required this.subtitle,
    required this.leadingLabel,
    required this.trailing,
    this.meta,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String leadingLabel;
  final Widget trailing;
  final String? meta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final meta = this.meta;
    final onTap = this.onTap;

    final card = Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              leadingLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (meta != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.muted,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );

    if (onTap == null) {
      return card;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: card,
    );
  }
}
