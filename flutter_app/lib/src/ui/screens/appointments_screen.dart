import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/appointment.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import '../../services/patient_api_service.dart';
import '../widgets/status_chip.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late Future<LoadResult<List<Appointment>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadAppointments();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadAppointments();
    });
    try {
      await _future;
    } catch (_) {}
  }

  Future<LoadResult<List<Appointment>>> _loadAppointments() {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      return Future.error(
          ApiException('Your session expired. Please log in again.'));
    }

    return widget.authStore.api.fetchAppointments(token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<LoadResult<List<Appointment>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final message = snapshot.error is ApiException
                  ? (snapshot.error as ApiException).message
                  : 'Unable to load appointments.';
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [Text(message)],
              );
            }

            final result = snapshot.data;
            final appointments = result?.data ?? const <Appointment>[];

            if (appointments.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (result?.isFromCache ?? false)
                    const _OfflineNotice(
                      message: 'Showing appointments saved on this device.',
                    ),
                  const SizedBox(height: 80),
                  const Center(child: Text('No appointments found.')),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: appointments.length +
                  ((result?.isFromCache ?? false) ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if ((result?.isFromCache ?? false) && index == 0) {
                  return const _OfflineNotice(
                    message: 'Showing appointments saved on this device.',
                  );
                }

                final appointment = appointments[
                    (result?.isFromCache ?? false) ? index - 1 : index];
                final clinicName = appointment.clinicName;
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppTheme.fade(AppTheme.teal, 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.calendar_month,
                                  color: AppTheme.teal),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appointment.procedure ??
                                        'General appointment',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    appointment.appointmentNo,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppTheme.muted,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            StatusChip(appointment.status),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '${appointment.appointmentDate} at ${appointment.formattedTime}',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          appointment.dentistName ?? 'Dentist to be assigned',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (clinicName != null && clinicName.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            clinicName,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.muted,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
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
