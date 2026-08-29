import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/dashboard_data.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import '../../services/patient_api_service.dart';
import '../widgets/status_chip.dart';

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'GOOD MORNING';
  if (hour < 17) return 'GOOD AFTERNOON';
  return 'GOOD EVENING';
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<LoadResult<DashboardData>> _future;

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

  Future<LoadResult<DashboardData>> _loadDashboard() {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      return Future.error(
          ApiException('Your session expired. Please log in again.'));
    }

    return widget.authStore.api.fetchDashboard(token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<LoadResult<DashboardData>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final message = snapshot.error is ApiException
                  ? (snapshot.error as ApiException).message
                  : 'Unable to load dashboard.';

              return ListView(
                padding: const EdgeInsets.all(24),
                children: [Text(message)],
              );
            }

            final result = snapshot.data;
            if (result == null) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [Text('Unable to load dashboard.')],
              );
            }

            final data = result.data;
            final currency =
                NumberFormat.currency(locale: 'en_PH', symbol: 'PHP ');

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (result.isFromCache) ...[
                  const _OfflineNotice(
                    message:
                        'Showing the last saved dashboard data from this device.',
                  ),
                  const SizedBox(height: 12),
                ],
                // --- Hero card ---
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF0A1828),
                        Color(0xFF0C2B3A),
                        Color(0xFF0A2A28)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0A1828).withAlpha(60),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5EEAD4).withAlpha(25),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _greeting(),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: const Color(0xFF5EEAD4),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                    fontSize: 11,
                                  ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF5EEAD4).withAlpha(40),
                                  const Color(0xFF5EEAD4).withAlpha(15),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                  color: const Color(0x445EEAD4), width: 2),
                            ),
                            child: Center(
                              child: Text(
                                data.patient.firstName.isNotEmpty
                                    ? data.patient.firstName
                                        .substring(0, 1)
                                        .toUpperCase()
                                    : '?',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      color: const Color(0xFF5EEAD4),
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        data.patient.fullName,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontSize: 26,
                            ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _HeroPill(
                            icon: Icons.calendar_today_outlined,
                            label: DateFormat('EEEE, MMMM d, y')
                                .format(DateTime.now()),
                          ),
                          _HeroPill(
                            icon: Icons.local_hospital_outlined,
                            label: data.patient.clinic?.name ?? 'CS Dental',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // --- Stats row ---
                Row(
                  children: [
                    _StatCard(
                      label: 'Total Visits',
                      value: '${data.totalVisits}',
                      icon: Icons.check_circle_outline,
                      iconColor: AppTheme.teal,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Upcoming',
                      value: '${data.upcomingCount}',
                      icon: Icons.event_outlined,
                      iconColor: const Color(0xFF3B82F6),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _BillCard(
                  label: 'Pending Bills',
                  value: currency.format(data.pendingBills),
                  hasBalance: data.pendingBills > 0,
                ),
                const SizedBox(height: 20),

                // --- Upcoming appointments ---
                _SectionHeader(
                    title: 'Upcoming Appointments', icon: Icons.calendar_month),
                const SizedBox(height: 10),
                if (data.upcomingAppointments.isEmpty)
                  _EmptyState(
                    icon: Icons.event_available,
                    message: 'No upcoming appointments',
                    subtitle: 'Book one from the Book tab',
                  )
                else
                  ...data.upcomingAppointments.map(
                    (a) => _AppointmentTile(
                      procedure: a.procedure ?? 'General consultation',
                      dateTime: '${a.appointmentDate} at ${a.formattedTime}',
                      subtitle: a.clinicName ?? 'Clinic not assigned',
                      status: a.status,
                    ),
                  ),
                const SizedBox(height: 20),

                // --- Recent visits ---
                _SectionHeader(title: 'Recent Visits', icon: Icons.history),
                const SizedBox(height: 10),
                if (data.recentAppointments.isEmpty)
                  _EmptyState(
                    icon: Icons.medical_services_outlined,
                    message: 'No completed visits yet',
                    subtitle: 'Your visit history will appear here',
                  )
                else
                  ...data.recentAppointments.map(
                    (a) => _AppointmentTile(
                      procedure: a.procedure ?? 'Completed appointment',
                      dateTime: a.appointmentDate,
                      subtitle: a.dentistName ?? 'Assigned dentist',
                      status: a.status,
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.label,
    required this.value,
    required this.hasBalance,
  });

  final String label;
  final String value;
  final bool hasBalance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: hasBalance ? const Color(0xFFFFF7ED) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasBalance ? const Color(0xFFFED7AA) : AppTheme.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (hasBalance ? const Color(0xFFF97316) : AppTheme.muted)
                  .withAlpha(22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              color: hasBalance ? const Color(0xFFF97316) : AppTheme.muted,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: hasBalance
                            ? const Color(0xFFC2410C)
                            : AppTheme.text,
                      ),
                ),
              ],
            ),
          ),
          if (hasBalance)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFED7AA),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Unpaid',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFC2410C),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.muted),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.message,
    required this.subtitle,
  });

  final IconData icon;
  final String message;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.teal.withAlpha(18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.teal, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({
    required this.procedure,
    required this.dateTime,
    required this.subtitle,
    required this.status,
  });

  final String procedure;
  final String dateTime;
  final String subtitle;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.teal.withAlpha(18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medical_services_outlined,
                color: AppTheme.teal, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  procedure,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  dateTime,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip(status),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.fade(Colors.white, 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.fade(Colors.white, 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF5EEAD4), size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.fade(Colors.white, 0.8),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
