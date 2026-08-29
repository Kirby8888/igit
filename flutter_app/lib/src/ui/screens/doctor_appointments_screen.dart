import 'package:flutter/material.dart';

import '../../models/doctor_appointment.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';
import '../widgets/status_chip.dart';
import 'doctor_patient_chart_screen.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({super.key, required this.authStore});

  final DoctorAuthStore authStore;

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  late Future<List<DoctorAppointment>> _future;
  int? _updatingAppointmentId;
  String? _message;
  bool _isError = false;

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

  Future<List<DoctorAppointment>> _loadAppointments() {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      return Future.error(
          ApiException('Your session expired. Please log in again.'));
    }

    return widget.authStore.api.fetchAppointments(token);
  }

  Future<void> _changeStatus(
      DoctorAppointment appointment, String status) async {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _message = 'Your session expired. Please log in again.';
        _isError = true;
      });
      return;
    }

    setState(() {
      _updatingAppointmentId = appointment.id;
      _message = null;
      _isError = false;
    });

    try {
      await widget.authStore.api.updateAppointmentStatus(
        token: token,
        appointmentId: appointment.id,
        status: status,
      );
      if (!mounted) return;
      setState(() {
        _message =
            '${appointment.appointmentNo} updated to ${status.replaceAll('_', ' ')}.';
        _isError = false;
      });
      await _refresh();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to update appointment status right now.';
        _isError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _updatingAppointmentId = null);
      }
    }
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
    final message = _message;

    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<DoctorAppointment>>(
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
                padding: const EdgeInsets.all(24),
                children: [Text(message)],
              );
            }

            final appointments = snapshot.data ?? const [];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assigned Schedule',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'A mobile view of the same appointment queue shown in the doctor web dashboard.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                SectionCard(
                  title: 'Assigned Schedule',
                  child: appointments.isEmpty
                      ? const Text('No appointments assigned yet.')
                      : Column(
                          children: appointments.map(
                            (appointment) {
                              final patientPhone = appointment.patientPhone;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAFBFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 68,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: const Color(0xFFE2E8F0)),
                                          ),
                                          child: Column(
                                            children: [
                                              Text(
                                                appointment.appointmentDate,
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                appointment.formattedTime,
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                appointment.patientName ??
                                                    'Patient',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                appointment.procedure ??
                                                    'General consultation',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium,
                                              ),
                                              if (patientPhone != null &&
                                                  patientPhone.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  patientPhone,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: const Color(
                                                            0xFF64748B),
                                                      ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 94,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              StatusChip(appointment.status),
                                              const SizedBox(height: 8),
                                              _updatingAppointmentId ==
                                                      appointment.id
                                                  ? const SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                              strokeWidth: 2),
                                                    )
                                                  : PopupMenuButton<String>(
                                                      tooltip: 'Update status',
                                                      onSelected: (status) =>
                                                          _changeStatus(
                                                              appointment,
                                                              status),
                                                      itemBuilder: (context) =>
                                                          const [
                                                        PopupMenuItem(
                                                            value: 'pending',
                                                            child: Text(
                                                                'Pending')),
                                                        PopupMenuItem(
                                                            value: 'confirmed',
                                                            child: Text(
                                                                'Confirmed')),
                                                        PopupMenuItem(
                                                            value:
                                                                'in_progress',
                                                            child: Text(
                                                                'In progress')),
                                                        PopupMenuItem(
                                                            value: 'completed',
                                                            child: Text(
                                                                'Completed')),
                                                        PopupMenuItem(
                                                            value: 'cancelled',
                                                            child: Text(
                                                                'Cancelled')),
                                                        PopupMenuItem(
                                                            value: 'no_show',
                                                            child: Text(
                                                                'No show')),
                                                      ],
                                                      child: const Icon(
                                                          Icons.more_horiz),
                                                    ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _openDentalChart(appointment),
                                        icon: const Icon(
                                            Icons.assignment_ind_outlined),
                                        label: const Text('Dental Chart'),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ).toList(),
                        ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 12),
                  _StatusMessage(message: message, isError: _isError),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final background =
        isError ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5);
    final border = isError ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0);
    final foreground =
        isError ? const Color(0xFF991B1B) : const Color(0xFF047857);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
