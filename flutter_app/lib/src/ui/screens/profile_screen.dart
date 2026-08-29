import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/clinic.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.authStore,
    this.returnToBookingOnComplete = false,
    this.bookingClinicId,
  });

  final AuthStore authStore;
  final bool returnToBookingOnComplete;
  final int? bookingClinicId;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _middleNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _occupationController;
  late final TextEditingController _civilStatusController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _referredByController;
  late final TextEditingController _previousDentistController;
  late final TextEditingController _physicianNameController;
  late final TextEditingController _physicianSpecialtyController;
  late final TextEditingController _physicianOfficeController;
  late final TextEditingController _physicianPhoneController;
  late final TextEditingController _bleedingTimeController;
  late final TextEditingController _bloodTypeController;
  late final TextEditingController _bloodPressureController;

  List<Clinic> _clinics = const [];
  Clinic? _selectedClinic;
  DateTime? _birthDate;
  DateTime? _lastDentalVisit;
  String _gender = 'male';
  bool _loadingClinics = true;
  bool _isSaving = false;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    final patient = widget.authStore.patient;
    final chart = patient?.dentalChartPatientRecord;

    _firstNameController =
        TextEditingController(text: patient?.firstName ?? '');
    _middleNameController =
        TextEditingController(text: patient?.middleName ?? '');
    _lastNameController = TextEditingController(text: patient?.lastName ?? '');
    _phoneController = TextEditingController(text: patient?.phone ?? '');
    _addressController = TextEditingController(text: patient?.address ?? '');
    _cityController = TextEditingController(text: patient?.city ?? '');
    _occupationController =
        TextEditingController(text: patient?.occupation ?? '');
    _civilStatusController =
        TextEditingController(text: patient?.civilStatus ?? '');
    _emergencyNameController =
        TextEditingController(text: patient?.emergencyContactName ?? '');
    _emergencyPhoneController =
        TextEditingController(text: patient?.emergencyContactPhone ?? '');
    _referredByController =
        TextEditingController(text: patient?.referredBy ?? '');
    _previousDentistController =
        TextEditingController(text: chart?.previousDentist ?? '');
    _physicianNameController =
        TextEditingController(text: chart?.physicianName ?? '');
    _physicianSpecialtyController =
        TextEditingController(text: chart?.physicianSpecialty ?? '');
    _physicianOfficeController =
        TextEditingController(text: chart?.physicianOffice ?? '');
    _physicianPhoneController =
        TextEditingController(text: chart?.physicianPhone ?? '');
    _bleedingTimeController =
        TextEditingController(text: chart?.bleedingTime ?? '');
    _bloodTypeController = TextEditingController(text: chart?.bloodType ?? '');
    _bloodPressureController =
        TextEditingController(text: chart?.bloodPressure ?? '');

    if (patient != null &&
        ['male', 'female', 'other'].contains(patient.gender)) {
      _gender = patient.gender;
    }
    _birthDate = _parseDate(patient?.dateOfBirth);
    _lastDentalVisit = _parseDate(chart?.lastDentalVisit);

    _loadClinics();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _occupationController.dispose();
    _civilStatusController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _referredByController.dispose();
    _previousDentistController.dispose();
    _physicianNameController.dispose();
    _physicianSpecialtyController.dispose();
    _physicianOfficeController.dispose();
    _physicianPhoneController.dispose();
    _bleedingTimeController.dispose();
    _bloodTypeController.dispose();
    _bloodPressureController.dispose();
    super.dispose();
  }

  Future<void> _loadClinics() async {
    try {
      final result = await widget.authStore.api.fetchClinics();
      final patient = widget.authStore.patient;
      final bookingClinic = _clinicById(result.data, widget.bookingClinicId);
      final patientClinic = _clinicById(result.data, patient?.clinicId);

      if (!mounted) return;
      setState(() {
        _clinics = result.data;
        _selectedClinic = bookingClinic ??
            patientClinic ??
            (result.data.isNotEmpty ? result.data.first : null);
        _loadingClinics = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingClinics = false);
    }
  }

  Clinic? _clinicById(List<Clinic> clinics, int? clinicId) {
    if (clinicId == null) return null;
    for (final clinic in clinics) {
      if (clinic.id == clinicId) {
        return clinic;
      }
    }
    return null;
  }

  Future<void> _pickDate({
    required DateTime? initialDate,
    required ValueChanged<DateTime?> onPicked,
    bool allowToday = true,
  }) async {
    final now = DateUtils.dateOnly(DateTime.now());
    final firstDate = DateUtils.dateOnly(DateTime(1900));
    final lastDate = allowToday ? now : now.subtract(const Duration(days: 1));
    final defaultDate =
        DateUtils.dateOnly(allowToday ? now : DateTime(now.year - 18));
    final safeInitialDate =
        _clampDate(initialDate ?? defaultDate, firstDate, lastDate);

    DateTime? result;
    try {
      result = await showDatePicker(
        context: context,
        initialDate: safeInitialDate,
        firstDate: firstDate,
        lastDate: lastDate,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to open the date picker right now.';
        _isError = true;
      });
      return;
    }

    if (!mounted || result == null) return;
    onPicked(DateUtils.dateOnly(result));
  }

  Future<void> _save() async {
    try {
      await _saveProfile();
    } catch (error, stackTrace) {
      debugPrint('Patient record save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _message =
            'Unable to save the patient record right now. Please review the form and try again.';
        _isError = true;
        _isSaving = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _message = 'Your session expired. Please log in again.';
        _isError = true;
      });
      return;
    }

    if (_birthDate == null) {
      setState(() {
        _message = 'Date of birth is required.';
        _isError = true;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
      _isError = false;
    });

    try {
      final selectedClinicId = _selectedClinic?.id;
      final patient = await widget.authStore.api.updateProfile(token, {
        'first_name': _firstNameController.text.trim(),
        'middle_name': _middleNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'gender': _gender,
        'date_of_birth': _formatDate(_birthDate),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'occupation': _occupationController.text.trim(),
        'civil_status': _civilStatusController.text.trim(),
        'emergency_contact_name': _emergencyNameController.text.trim(),
        'emergency_contact_phone': _emergencyPhoneController.text.trim(),
        'referred_by': _referredByController.text.trim(),
        if (selectedClinicId != null) 'clinic_id': selectedClinicId,
        'previous_dentist': _previousDentistController.text.trim(),
        'last_dental_visit': _formatDate(_lastDentalVisit),
        'physician_name': _physicianNameController.text.trim(),
        'physician_specialty': _physicianSpecialtyController.text.trim(),
        'physician_office': _physicianOfficeController.text.trim(),
        'physician_phone': _physicianPhoneController.text.trim(),
        'bleeding_time': _bleedingTimeController.text.trim(),
        'blood_type': _bloodTypeController.text.trim(),
        'blood_pressure': _bloodPressureController.text.trim(),
      });

      await widget.authStore.refreshPatient();
      if (!mounted) return;
      if (widget.returnToBookingOnComplete && patient.canBookAppointments) {
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _message = patient.canBookAppointments
            ? 'Dental chart patient information record saved. You can now book an appointment.'
            : 'Record saved. Please complete the missing required fields before booking.';
        _isError = !patient.canBookAppointments;
        _isSaving = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _isError = true;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to save the patient record right now.';
        _isError = true;
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.authStore.patient;
    final message = _message;
    final sourceRecordMessage = widget.returnToBookingOnComplete
        ? 'Complete this shared web patient record to finish your appointment booking. The clinic you chose is selected for this record.'
        : 'This record comes from your web patient portal. Updates saved here use the same patient account.';

    if (patient == null) {
      return const Scaffold(
        body: Center(
          child: Text('Your session expired. Please log in again.'),
        ),
      );
    }

    final missingFields = patient.missingRequiredBookingFields;
    final useBookingClinic =
        widget.returnToBookingOnComplete && widget.bookingClinicId != null;

    return Scaffold(
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.authStore.isUsingOfflineData) ...[
              const _Notice(
                message:
                    'You are viewing the last saved profile data from this device.',
                isError: false,
              ),
              const SizedBox(height: 12),
            ],
            _Notice(
              message: sourceRecordMessage,
              isError: false,
            ),
            const SizedBox(height: 12),
            if (!patient.canBookAppointments) ...[
              _Notice(
                message: missingFields.isEmpty
                    ? 'Complete and save this dental chart patient information record before booking.'
                    : 'Complete and save this record before booking. Missing: ${missingFields.join(', ')}.',
                isError: true,
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, AppTheme.navy2],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patient.fullName.isEmpty
                        ? 'Patient Information Record'
                        : patient.fullName,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Patient ID: ${patient.patientId.isEmpty ? 'Pending clinic assignment' : patient.patientId}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.fade(Colors.white, 0.72),
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Personal Information',
              children: [
                _Input(
                    controller: _firstNameController,
                    label: 'First name',
                    requiredField: true),
                _Input(controller: _middleNameController, label: 'Middle name'),
                _Input(
                    controller: _lastNameController,
                    label: 'Last name',
                    requiredField: true),
                _ChoiceField<String>(
                  label: 'Gender',
                  value: _gender,
                  options: const [
                    _ChoiceOption(value: 'male', label: 'Male'),
                    _ChoiceOption(value: 'female', label: 'Female'),
                    _ChoiceOption(value: 'other', label: 'Other'),
                  ],
                  onChanged: (value) => setState(() => _gender = value),
                ),
                _DateField(
                  label: 'Date of birth',
                  value: _formatDate(_birthDate),
                  onTap: () => _pickDate(
                    initialDate: _birthDate,
                    allowToday: false,
                    onPicked: (date) => setState(() => _birthDate = date),
                  ),
                ),
                _Input(
                    controller: _phoneController,
                    label: 'Cell/Mobile number',
                    requiredField: true),
                _Input(
                    controller: _addressController,
                    label: 'Home address',
                    requiredField: true,
                    maxLines: 2),
                _Input(controller: _cityController, label: 'City'),
                _Input(
                    controller: _occupationController,
                    label: 'Occupation',
                    requiredField: true),
                _Input(
                    controller: _civilStatusController, label: 'Civil status'),
                _Input(
                    controller: _emergencyNameController,
                    label: 'Emergency contact name'),
                _Input(
                    controller: _emergencyPhoneController,
                    label: 'Emergency contact phone'),
                _Input(controller: _referredByController, label: 'Referred by'),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Clinic and Dental History',
              children: [
                _loadingClinics
                    ? const LinearProgressIndicator()
                    : useBookingClinic
                        ? _SelectedClinicField(clinic: _selectedClinic)
                        : _ClinicChoiceField(
                            clinics: _clinics,
                            selectedClinic: _selectedClinic,
                            onChanged: (clinic) =>
                                setState(() => _selectedClinic = clinic),
                          ),
                _Input(
                    controller: _previousDentistController,
                    label: 'Previous dentist'),
                _DateField(
                  label: 'Last dental visit',
                  value: _formatDate(_lastDentalVisit),
                  onTap: () => _pickDate(
                    initialDate: _lastDentalVisit,
                    onPicked: (date) => setState(() => _lastDentalVisit = date),
                  ),
                ),
                _Input(
                    controller: _physicianNameController,
                    label: 'Physician name'),
                _Input(
                    controller: _physicianSpecialtyController,
                    label: 'Physician specialty'),
                _Input(
                    controller: _physicianOfficeController,
                    label: 'Physician office address'),
                _Input(
                    controller: _physicianPhoneController,
                    label: 'Physician phone'),
                _Input(
                    controller: _bleedingTimeController,
                    label: 'Bleeding time'),
                _Input(controller: _bloodTypeController, label: 'Blood type'),
                _Input(
                    controller: _bloodPressureController,
                    label: 'Blood pressure'),
              ],
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              _Notice(message: message, isError: _isError),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(widget.returnToBookingOnComplete
                      ? 'Save and Continue Booking'
                      : 'Save Patient Record'),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    return parsed == null ? null : DateUtils.dateOnly(parsed);
  }

  String? _formatDate(DateTime? value) {
    return value?.toIso8601String().split('T').first;
  }

  DateTime _clampDate(DateTime value, DateTime firstDate, DateTime lastDate) {
    final date = DateUtils.dateOnly(value);
    if (date.isBefore(firstDate)) return firstDate;
    if (date.isAfter(lastDate)) return lastDate;
    return date;
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final child in children) ...[
            child,
            if (child != children.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _ChoiceOption<T> {
  const _ChoiceOption({
    required this.value,
    required this.label,
  });

  final T value;
  final String label;
}

class _ChoiceField<T> extends StatelessWidget {
  const _ChoiceField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<_ChoiceOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = option.value == value;

            return ChoiceChip(
              label: Text(option.label),
              selected: isSelected,
              onSelected: (_) => onChanged(option.value),
              selectedColor: AppTheme.fade(AppTheme.teal, 0.14),
              side: BorderSide(
                color: isSelected ? AppTheme.teal : AppTheme.border,
              ),
              labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isSelected ? AppTheme.teal : AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SelectedClinicField extends StatelessWidget {
  const _SelectedClinicField({required this.clinic});

  final Clinic? clinic;

  @override
  Widget build(BuildContext context) {
    final clinicName = clinic?.name.trim();

    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Selected clinic'),
      child: Text(
        clinicName == null || clinicName.isEmpty
            ? 'Clinic selected for this booking'
            : clinicName,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.text,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _ClinicChoiceField extends StatelessWidget {
  const _ClinicChoiceField({
    required this.clinics,
    required this.selectedClinic,
    required this.onChanged,
  });

  final List<Clinic> clinics;
  final Clinic? selectedClinic;
  final ValueChanged<Clinic> onChanged;

  @override
  Widget build(BuildContext context) {
    if (clinics.isEmpty) {
      return const Text('No active clinics are available right now.');
    }

    final selectedClinicId = selectedClinic?.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Clinic for this patient record',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: clinics.map((clinic) {
            final isSelected = selectedClinicId == clinic.id;
            final clinicName = clinic.name.trim().isEmpty
                ? 'Clinic ${clinic.id}'
                : clinic.name;

            return ChoiceChip(
              label: Text(clinicName),
              selected: isSelected,
              onSelected: (_) => onChanged(clinic),
              selectedColor: AppTheme.fade(AppTheme.teal, 0.14),
              side: BorderSide(
                color: isSelected ? AppTheme.teal : AppTheme.border,
              ),
              labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isSelected ? AppTheme.teal : AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.label,
    this.requiredField = false,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final bool requiredField;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration:
          InputDecoration(labelText: requiredField ? '$label *' : label),
      validator: requiredField
          ? (value) => (value == null || value.trim().isEmpty)
              ? '$label is required.'
              : null
          : null,
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(
          value ?? 'Select date',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: value == null ? AppTheme.muted : AppTheme.text,
              ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final background =
        isError ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB);
    final border = isError ? const Color(0xFFFECACA) : const Color(0xFFFDE68A);
    final foreground =
        isError ? const Color(0xFF991B1B) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(isError ? Icons.error_outline : Icons.info_outline,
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
