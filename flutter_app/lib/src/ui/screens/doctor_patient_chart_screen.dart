import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/doctor_appointment.dart';
import '../../models/doctor_treatment.dart';
import '../../models/patient_profile.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';
import '../widgets/doctor_odontogram_chart.dart';
import '../widgets/status_chip.dart';
import 'doctor_intraoral_exam_screen.dart';
import 'doctor_treatment_form_screen.dart';

class DoctorPatientChartScreen extends StatefulWidget {
  const DoctorPatientChartScreen({
    super.key,
    required this.authStore,
    required this.appointment,
  });

  final DoctorAuthStore authStore;
  final DoctorAppointment appointment;

  @override
  State<DoctorPatientChartScreen> createState() =>
      _DoctorPatientChartScreenState();
}

class _DoctorPatientChartScreenState extends State<DoctorPatientChartScreen> {
  PatientProfile? _patient;
  bool _isLoading = true;
  String? _message;
  bool _isError = false;
  List<DoctorTreatment> _treatments = [];
  bool _loadingTreatments = false;

  @override
  void initState() {
    super.initState();
    _patient = widget.appointment.patientProfile;
    if (_patient == null) {
      _loadPatientChart();
    } else {
      _isLoading = false;
      if (_patient!.dentalChartPatientRecord?.hasAnyValue != true) {
        _loadPatientChart(showErrors: false);
      }
    }
    _loadTreatments();
  }

  Future<void> _loadTreatments() async {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) return;
    final appointmentId = widget.appointment.id;

    if (!mounted) return;
    setState(() => _loadingTreatments = true);

    try {
      final treatments = await widget.authStore.api.fetchAppointmentTreatments(
        token: token,
        appointmentId: appointmentId,
      );
      if (!mounted) return;
      setState(() {
        _treatments = treatments;
        _loadingTreatments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTreatments = false);
    }
  }

  Future<void> _loadPatientChart({bool showErrors = true}) async {
    final token = widget.authStore.token;
    final patientId = widget.appointment.patientDatabaseId;

    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        if (showErrors && _patient == null) {
          _message = 'Your session expired. Please log in again.';
          _isError = true;
        }
        _isLoading = false;
      });
      return;
    }

    if (patientId == null || patientId <= 0) {
      if (!mounted) return;
      setState(() {
        if (showErrors && _patient == null) {
          _message =
              'Patient chart details are not available for this appointment.';
          _isError = true;
        }
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = null;
      _isError = false;
    });

    try {
      final patient = await widget.authStore.api.fetchPatientDentalChart(
        token: token,
        patientId: patientId,
      );

      if (!mounted) return;
      setState(() {
        _patient = patient;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (showErrors && _patient == null) {
          _message = error.statusCode == 404
              ? 'The patient dental chart route is not available on the backend yet.'
              : error.message;
          _isError = true;
        } else {
          _message = null;
          _isError = false;
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (showErrors && _patient == null) {
          _message = 'Unable to load the patient dental chart right now.';
          _isError = true;
        } else {
          _message = null;
          _isError = false;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _openIntraoralExam() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DoctorIntraoralExamScreen(
          authStore: widget.authStore,
          appointment: widget.appointment,
        ),
      ),
    );

    if (!mounted || saved != true) return;
    setState(() {
      _message = 'Intraoral examination saved.';
      _isError = false;
    });
    _loadPatientChart(showErrors: false);
  }

  Future<void> _openTreatmentForm({
    List<String> initialToothNumbers = const [],
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DoctorTreatmentFormScreen(
          authStore: widget.authStore,
          appointment: widget.appointment,
          initialToothNumbers: initialToothNumbers,
        ),
      ),
    );

    if (!mounted || saved != true) return;
    setState(() {
      _message = 'Treatment added.';
      _isError = false;
    });
    _loadTreatments();
  }

  Future<void> _editTreatment(DoctorTreatment treatment) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DoctorTreatmentFormScreen(
          authStore: widget.authStore,
          appointment: widget.appointment,
          treatment: treatment,
        ),
      ),
    );

    if (!mounted || saved != true) return;
    setState(() {
      _message = 'Treatment updated.';
      _isError = false;
    });
    _loadTreatments();
  }

  @override
  Widget build(BuildContext context) {
    final patient = _patient;
    final chart = patient?.dentalChartPatientRecord;
    final patientRows = _patientInfoRows(patient, widget.appointment);
    final contactRows = _contactRows(patient, widget.appointment);
    final hasChartInfo = chart?.hasAnyValue == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Patient Dental Chart')),
      body: RefreshIndicator(
        onRefresh: _loadPatientChart,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isLoading && patient == null) ...[
              const SizedBox(height: 160),
              const Center(child: CircularProgressIndicator()),
            ] else ...[
              _PatientHeader(
                appointment: widget.appointment,
                patient: patient,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 12),
              _DoctorActions(
                onIntraoralExam: _openIntraoralExam,
                onAddTreatment: _openTreatmentForm,
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                _StatusNotice(message: _message!, isError: _isError),
              ],
              const SizedBox(height: 16),
              DoctorOdontogramChart(
                onEditChart: _openTreatmentForm,
                onToothSelected: (toothNumber) => _openTreatmentForm(
                  initialToothNumbers: [toothNumber],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Appointment',
                child: _InfoList(
                  rows: [
                    _InfoItem('Appointment no.',
                        _value(widget.appointment.appointmentNo)),
                    _InfoItem(
                      'Date and time',
                      '${_value(widget.appointment.appointmentDate)} at ${_value(widget.appointment.formattedTime)}',
                    ),
                    _InfoItem('Clinic', _value(widget.appointment.clinicName)),
                    _InfoItem(
                        'Procedure', _value(widget.appointment.procedure)),
                    _InfoItem('Notes', _value(widget.appointment.notes)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Patient Information',
                child: patient == null
                    ? const Text('No patient information is available.')
                    : patientRows.isEmpty
                        ? const Text(
                            'Full patient information was not included in the doctor appointment response.',
                          )
                        : _InfoList(
                            rows: patientRows,
                          ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Contact and Emergency',
                child: patient == null
                    ? const Text('No contact information is available.')
                    : contactRows.isEmpty
                        ? const Text(
                            'Contact and emergency details were not included in the doctor appointment response.',
                          )
                        : _InfoList(
                            rows: contactRows,
                          ),
              ),
              const SizedBox(height: 16),
              _TreatmentsCard(
                treatments: _treatments,
                isLoading: _loadingTreatments,
                onEdit: _editTreatment,
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Dental History',
                child: !hasChartInfo
                    ? const Text(
                        'Dental chart fields were not included in the doctor appointment response.',
                      )
                    : _InfoList(
                        rows: _dentalHistoryRows(chart!),
                      ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Medical Notes',
                child: !hasChartInfo
                    ? const Text(
                        'Medical chart fields were not included in the doctor appointment response.',
                      )
                    : _InfoList(
                        rows: _medicalNoteRows(chart!),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DoctorActions extends StatelessWidget {
  const _DoctorActions({
    required this.onIntraoralExam,
    required this.onAddTreatment,
  });

  final VoidCallback onIntraoralExam;
  final VoidCallback onAddTreatment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          OutlinedButton.icon(
            onPressed: onIntraoralExam,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Intraoral Exam'),
          ),
          FilledButton.icon(
            onPressed: onAddTreatment,
            icon: const Icon(Icons.medical_services_outlined),
            label: const Text('Add Treatment'),
          ),
        ],
      ),
    );
  }
}

class _PatientHeader extends StatelessWidget {
  const _PatientHeader({
    required this.appointment,
    required this.patient,
    required this.isLoading,
  });

  final DoctorAppointment appointment;
  final PatientProfile? patient;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final patientName = _value(patient?.fullName ?? appointment.patientName,
        fallback: 'Patient');
    final patientCode =
        _value(patient?.patientId ?? appointment.patientId, fallback: 'No ID');
    final phone = _value(patient?.phone ?? appointment.patientPhone);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.fade(AppTheme.teal, 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment_ind_outlined,
                  color: AppTheme.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patientName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      patientCode,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.muted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              StatusChip(appointment.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            phone,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (isLoading) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}

class _InfoList extends StatelessWidget {
  const _InfoList({required this.rows});

  final List<_InfoItem> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in rows) ...[
          _InfoRow(item: row),
          if (row != rows.last) const Divider(height: 18),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 126,
          child: Text(
            item.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            item.value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.text,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _InfoItem {
  const _InfoItem(this.label, this.value);

  final String label;
  final String value;
}

class _StatusNotice extends StatelessWidget {
  const _StatusNotice({required this.message, required this.isError});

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
      child: Row(
        children: [
          Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
              color: foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TreatmentsCard extends StatelessWidget {
  const _TreatmentsCard({
    required this.treatments,
    required this.isLoading,
    required this.onEdit,
  });

  final List<DoctorTreatment> treatments;
  final bool isLoading;
  final void Function(DoctorTreatment) onEdit;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Treatments',
      child: isLoading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            )
          : treatments.isEmpty
              ? const Text('No treatments recorded for this appointment.')
              : Column(
                  children: [
                    for (final t in treatments) ...[
                      _TreatmentRow(treatment: t, onEdit: onEdit),
                      if (t != treatments.last)
                        const Divider(height: 18),
                    ],
                  ],
                ),
    );
  }
}

class _TreatmentRow extends StatelessWidget {
  const _TreatmentRow({required this.treatment, required this.onEdit});

  final DoctorTreatment treatment;
  final void Function(DoctorTreatment) onEdit;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_PH', symbol: '₱');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                treatment.procedure ?? 'Treatment',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                '${_formatDate(treatment.treatmentDate)} · ${currency.format(treatment.fee)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.muted,
                    ),
              ),
              if (treatment.toothNumbers.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Teeth: ${treatment.toothNumbers.join(', ')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                      ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(treatment.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                treatment.status.replaceAll('_', ' ').toUpperCase(),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _statusColor(treatment.status),
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => onEdit(treatment),
              icon: const Icon(Icons.edit_outlined, size: 14),
              label: const Text('Edit'),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    return switch (status.toLowerCase()) {
      'completed' => const Color(0xFF059669),
      'in_progress' => const Color(0xFF2563EB),
      'planned' => const Color(0xFFD4A843),
      _ => AppTheme.muted,
    };
  }
}

String _value(String? value, {String fallback = 'Not provided'}) {
  final normalized = value?.trim();
  return normalized == null || normalized.isEmpty ? fallback : normalized;
}

String _formatDate(String? value) {
  final normalized = value?.trim();
  if (normalized == null || normalized.isEmpty) return 'Not provided';

  final parsed = DateTime.tryParse(normalized);
  if (parsed == null) return normalized;

  return DateFormat('MMM d, y').format(parsed);
}

List<_InfoItem> _dentalHistoryRows(DentalChartPatientRecord chart) {
  return [
    _InfoItem('Previous dentist', _value(chart.previousDentist)),
    _InfoItem('Last dental visit', _formatDate(chart.lastDentalVisit)),
  ];
}

List<_InfoItem> _medicalNoteRows(DentalChartPatientRecord chart) {
  return [
    _InfoItem('Physician name', _value(chart.physicianName)),
    _InfoItem('Specialty', _value(chart.physicianSpecialty)),
    _InfoItem('Office address', _value(chart.physicianOffice)),
    _InfoItem('Physician phone', _value(chart.physicianPhone)),
    _InfoItem('Bleeding time', _value(chart.bleedingTime)),
    _InfoItem('Blood type', _value(chart.bloodType)),
    _InfoItem('Blood pressure', _value(chart.bloodPressure)),
  ];
}

List<_InfoItem> _patientInfoRows(
  PatientProfile? patient,
  DoctorAppointment appointment,
) {
  if (patient == null) return const [];

  return [
    _optionalItem('Patient ID', patient.patientId,
        fallback: appointment.patientId),
    _optionalItem(
      'Full name',
      patient.fullName,
      fallback: appointment.patientName,
    ),
    _optionalItem('First name', patient.firstName),
    _optionalItem('Middle name', patient.middleName),
    _optionalItem('Last name', patient.lastName),
    _optionalItem('Gender', _formatOptionalGender(patient.gender)),
    _optionalItem('Date of birth', _formatOptionalDate(patient.dateOfBirth)),
    _optionalItem('Age', _ageValue(patient)),
    _optionalItem(
      'Clinic',
      patient.clinic?.name,
      fallback: appointment.clinicName,
    ),
  ].whereType<_InfoItem>().toList();
}

List<_InfoItem> _contactRows(
  PatientProfile? patient,
  DoctorAppointment appointment,
) {
  if (patient == null) return const [];

  return [
    _optionalItem('Phone', patient.phone, fallback: appointment.patientPhone),
    _optionalItem('Email', patient.email),
    _optionalItem('Address', patient.address),
    _optionalItem('City', patient.city),
    _optionalItem('Occupation', patient.occupation),
    _optionalItem('Civil status', patient.civilStatus),
    _optionalItem('Emergency contact', patient.emergencyContactName),
    _optionalItem('Emergency phone', patient.emergencyContactPhone),
    _optionalItem('Referred by', patient.referredBy),
  ].whereType<_InfoItem>().toList();
}

_InfoItem? _optionalItem(
  String label,
  String? value, {
  String? fallback,
}) {
  final normalized = value?.trim();
  final normalizedFallback = fallback?.trim();
  final displayValue = normalized != null && normalized.isNotEmpty
      ? normalized
      : normalizedFallback != null && normalizedFallback.isNotEmpty
          ? normalizedFallback
          : null;

  return displayValue == null ? null : _InfoItem(label, displayValue);
}

String? _formatOptionalGender(String? gender) {
  final normalized = gender?.trim();
  if (normalized == null || normalized.isEmpty) return null;

  return normalized[0].toUpperCase() + normalized.substring(1);
}

String? _formatOptionalDate(String? value) {
  final normalized = value?.trim();
  if (normalized == null || normalized.isEmpty) return null;

  final parsed = DateTime.tryParse(normalized);
  if (parsed == null) return normalized;

  return DateFormat('MMM d, y').format(parsed);
}

String? _ageValue(PatientProfile patient) {
  if (patient.age > 0) {
    return patient.age.toString();
  }

  final parsed = DateTime.tryParse(patient.dateOfBirth);
  if (parsed == null) return null;

  final now = DateTime.now();
  var age = now.year - parsed.year;
  final birthdayThisYear = DateTime(now.year, parsed.month, parsed.day);
  if (birthdayThisYear.isAfter(now)) {
    age -= 1;
  }

  return age >= 0 ? age.toString() : null;
}
