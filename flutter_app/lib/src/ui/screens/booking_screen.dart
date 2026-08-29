import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/clinic.dart';
import '../../models/notification.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import '../../services/notification_service.dart';
import '../../services/patient_api_service.dart';
import 'profile_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  static const _defaultProcedure = 'Consultation';

  final _notesController = TextEditingController();
  final _searchController = TextEditingController();
  late NotificationService _notificationService;

  List<Clinic> _clinics = const [];
  List<Clinic> _filteredClinics = const [];
  Clinic? _selectedClinic;
  int? _selectedDentistId;
  DateTime _selectedDate =
      DateUtils.dateOnly(DateTime.now().add(const Duration(days: 1)));
  BookingAvailability? _availability;
  Map<String, dynamic>? _selectedSlot;
  String? _message;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _notificationService = NotificationService();
    _bootstrap();
  }

  @override
  void dispose() {
    _notesController.dispose();
    _searchController.dispose();
    _notificationService.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      await widget.authStore.refreshPatient();
      final clinicsResult = await widget.authStore.api.fetchClinics();
      final clinics = clinicsResult.data;
      final patientClinicId = widget.authStore.patient?.clinicId;
      final preferredClinic = _clinicById(clinics, patientClinicId);

      if (!mounted) return;
      setState(() {
        _clinics = clinics;
        _filteredClinics = clinics;
        _selectedClinic =
            preferredClinic ?? (clinics.isNotEmpty ? clinics.first : null);
        _isLoading = false;
        _message = clinicsResult.isFromCache
            ? 'Clinic list loaded from this device. Internet is still required to view live time slots and confirm a booking.'
            : null;
      });

      await _loadAvailability();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to prepare booking right now: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAvailability({bool clearMessage = true}) async {
    final token = widget.authStore.token;
    final clinic = _selectedClinic;

    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _message = 'Your session expired. Please log in again.';
      });
      return;
    }

    if (clinic == null) {
      if (!mounted) return;
      setState(() {
        _availability = null;
        _message = 'Please choose a clinic first.';
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      if (clearMessage) {
        _message = null;
      }
      _selectedSlot = null;
    });

    try {
      final availability = await widget.authStore.api.fetchAvailability(
        token: token,
        clinicId: clinic.id,
        dentistId: _selectedDentistId,
        appointmentDate: _formatDate(_selectedDate),
      );

      if (!mounted) return;
      setState(() {
        _availability = availability;
        if (availability.bookingRestricted) {
          _message = availability.restrictionMessage ??
              'You already have an active appointment at this clinic.';
        }
        final dentistIds = _validDentistIds(availability.dentists);
        if (_selectedDentistId != null &&
            !dentistIds.contains(_selectedDentistId)) {
          _selectedDentistId = null;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _availability = null;
        _selectedSlot = null;
        _message = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _availability = null;
        _selectedSlot = null;
        _message = 'Unable to load available time slots right now.';
      });
    }
  }

  Future<void> _submit() async {
    try {
      await _submitBookingFlow();
    } catch (error, stackTrace) {
      debugPrint('Booking flow failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _message =
            'Unable to continue booking. Please review your appointment details and try again.';
      });
    }
  }

  Future<void> _submitBookingFlow() async {
    final draft = _bookingDraft();
    if (draft == null) {
      setState(
          () => _message = 'Please choose a clinic and available time slot.');
      return;
    }

    if (_selectedClinic == null || _selectedSlot == null) {
      setState(
          () => _message = 'Please choose a clinic and available time slot.');
      return;
    }

    final recordCompleted = await _openPatientRecord(
      continueBooking: true,
      bookingClinicId: draft.clinicId,
    );
    if (!mounted) return;

    if (recordCompleted &&
        widget.authStore.patient?.canBookAppointments == true) {
      await _bookSelectedAppointment(draft);
      return;
    }

    setState(() {
      final missing = widget.authStore.patient?.missingRequiredBookingFields ??
          const <String>[];
      _message = missing.isEmpty
          ? 'Please complete and save your patient information record to finish booking.'
          : 'Please complete your patient information record to finish booking. Missing: ${missing.join(', ')}.';
    });
  }

  _BookingDraft? _bookingDraft() {
    final clinic = _selectedClinic;
    final slotTime = _selectedSlot?['time']?.toString().trim();

    if (clinic == null || slotTime == null || slotTime.isEmpty) {
      return null;
    }

    return _BookingDraft(
      clinicId: clinic.id,
      dentistId: _selectedDentistId,
      date: _formatDate(_selectedDate),
      time: slotTime,
      procedure: _defaultProcedure,
      notes: _notesController.text.trim(),
    );
  }

  Future<void> _bookSelectedAppointment(_BookingDraft draft) async {
    final token = widget.authStore.token;

    if (token == null || token.isEmpty) {
      setState(() => _message = 'Your session expired. Please log in again.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _message = null;
    });

    try {
      final appointment = await widget.authStore.api.bookAppointment(
        token: token,
        clinicId: draft.clinicId,
        dentistId: draft.dentistId,
        date: draft.date,
        time: draft.time,
        notes: draft.notes,
      );

      if (!mounted) return;
      
      // Create notification for successful booking
      _notificationService.createAppointmentNotification(
        appointment,
        NotificationType.appointmentBooked,
      );
      
      setState(() {
        _message = 'Booking completed: ${appointment.appointmentNo}.';
        _isSubmitting = false;
      });
      await _loadAvailability(clearMessage: false);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to confirm this appointment right now.';
        _isSubmitting = false;
      });
    }
  }

  Future<bool> _openPatientRecord({
    bool continueBooking = false,
    int? bookingClinicId,
  }) async {
    if (widget.authStore.patient == null) {
      setState(() => _message = 'Your session expired. Please log in again.');
      return false;
    }

    try {
      final recordCompleted = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ProfileScreen(
            authStore: widget.authStore,
            returnToBookingOnComplete: continueBooking,
            bookingClinicId: bookingClinicId,
          ),
        ),
      );

      if (!mounted) return false;
      if (recordCompleted != true) {
        await widget.authStore.refreshPatient();
        if (!mounted) return false;
      }
      setState(() {});
      return recordCompleted == true ||
          widget.authStore.patient?.canBookAppointments == true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      setState(() => _message = error.message);
      return false;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _message = 'Unable to refresh your patient record.');
      return false;
    }
  }

  Future<void> _pickAppointmentDate() async {
    final firstDate = DateUtils.dateOnly(DateTime.now());
    final lastDate =
        DateUtils.dateOnly(DateTime.now().add(const Duration(days: 365)));
    final initialDate =
        _selectedDate.isBefore(firstDate) ? firstDate : _selectedDate;

    try {
      final date = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
      );

      if (!mounted || date == null) return;
      setState(() => _selectedDate = DateUtils.dateOnly(date));
      await _loadAvailability();
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Unable to open the appointment calendar.');
    }
  }

  void _selectClinic(Clinic clinic) {
    if (!mounted) return;
    setState(() {
      _selectedClinic = clinic;
      _selectedDentistId = null;
    });
    _loadAvailability();
  }

  void _filterClinics(String query) {
    setState(() {
      _isSearching = query.isNotEmpty;
      if (query.isEmpty) {
        _filteredClinics = _clinics;
      } else {
        _filteredClinics = _clinics.where((clinic) {
          final name = clinic.name.toLowerCase();
          final city = clinic.city?.toLowerCase() ?? '';
          final address = clinic.address?.toLowerCase() ?? '';
          final searchQuery = query.toLowerCase();
          
          return name.contains(searchQuery) || 
                 city.contains(searchQuery) || 
                 address.contains(searchQuery);
        }).toList();
      }
    });
  }

  void _selectDentist(int? value) {
    if (!mounted) return;
    setState(
        () => _selectedDentistId = value == null || value == 0 ? null : value);
    _loadAvailability();
  }

  Future<void> _showClinicDetails(Clinic clinic) async {
    final imageUrl = clinic.imageUrl;
    final description = clinic.description?.trim();

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.42,
            maxChildSize: 0.92,
            builder: (context, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: imageUrl == null || imageUrl.isEmpty
                        ? Container(
                            height: 180,
                            color: AppTheme.fade(AppTheme.teal, 0.12),
                            child: const Icon(Icons.local_hospital_outlined,
                                size: 54, color: AppTheme.teal),
                          )
                        : Image.network(
                            imageUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 180,
                              color: AppTheme.fade(AppTheme.teal, 0.12),
                              child: const Icon(Icons.local_hospital_outlined,
                                  size: 54, color: AppTheme.teal),
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Text(clinic.name,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    description != null && description.isNotEmpty
                        ? description
                        : 'Clinic information will be available soon.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                          height: 1.55,
                        ),
                  ),
                  const SizedBox(height: 18),
                  _ClinicInfoRow(
                      icon: Icons.place_outlined,
                      label: 'Address',
                      value: clinic.address ?? 'Not specified'),
                  _ClinicInfoRow(
                      icon: Icons.location_city_outlined,
                      label: 'City',
                      value: clinic.city ?? 'Not specified'),
                  _ClinicInfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: clinic.phone ?? 'Not specified'),
                  _ClinicInfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: clinic.email ?? 'Not specified'),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _selectClinic(clinic);
                    },
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Book Appointment'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Unable to open clinic details.');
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

  int? _readInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  bool _readBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  Set<int> _validDentistIds(List<Map<String, dynamic>> dentists) {
    return dentists
        .map((dentist) => _readInt(dentist['id']))
        .whereType<int>()
        .where((id) => id > 0)
        .toSet();
  }

  List<_DentistOption> _dentistOptions() {
    final seen = <int>{};
    final options = <_DentistOption>[
      const _DentistOption(id: 0, label: 'Any available dentist'),
    ];

    final dentists = _availability?.dentists ?? const <Map<String, dynamic>>[];
    for (final dentist in dentists) {
      
      final id = _readInt(dentist['id']);
      if (id == null || id <= 0 || !seen.add(id)) continue;

      final name = dentist['name']?.toString().trim();
      final displayName = name == null || name.isEmpty ? 'Dentist' : name;
      
      options.add(
        _DentistOption(
          id: id,
          label: 'Dr. $displayName',
        ),
      );
    }

    return options;
  }

  int _selectedDentistValue(List<_DentistOption> options) {
    final selectedDentistId = _selectedDentistId;
    if (selectedDentistId != null &&
        options.any((option) => option.id == selectedDentistId)) {
      return selectedDentistId;
    }
    return 0;
  }

  Widget _dentistSelector(
    BuildContext context,
    List<_DentistOption> options,
    int selectedValue,
  ) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preferred dentist',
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
            final isSelected = selectedValue == option.id;

            return ChoiceChip(
              label: Text(option.label),
              selected: isSelected,
              onSelected: (_) => _selectDentist(option.id),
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

  String _formatDate(DateTime date) {
    return DateUtils.dateOnly(date).toIso8601String().split('T').first;
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    final dentistOptions = _dentistOptions();
    final selectedDentistValue = _selectedDentistValue(dentistOptions);
    final missingFields =
        widget.authStore.patient?.missingRequiredBookingFields ??
            const <String>[];
    final selectedSlotTime = _selectedSlot?['time']?.toString() ?? '';
    final hasAppointmentDetails =
        _selectedClinic != null && selectedSlotTime.isNotEmpty;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navy, AppTheme.navy2],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appointment Wizard',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Browse clinics, choose a date and time, add optional notes, complete your patient information record, and finish booking.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.fade(Colors.white, 0.72),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose a Clinic',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border, width: 1.5),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterClinics,
              decoration: InputDecoration(
                hintText: 'Search clinics by name, city, or address...',
                prefixIcon: const Icon(Icons.search),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_isSearching && _filteredClinics.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No clinics found matching your search.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted),
              ),
            )
          else if (_filteredClinics.isEmpty)
            const Text('No active clinics are available right now.')
          else
            ..._filteredClinics.map(
              (clinic) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ClinicCard(
                  clinic: clinic,
                  isSelected: _selectedClinic?.id == clinic.id,
                  onSelect: () => _selectClinic(clinic),
                  onView: () => _showClinicDetails(clinic),
                ),
              ),
            ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _pickAppointmentDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.fade(AppTheme.teal, 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_today_outlined,
                      color: AppTheme.teal,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Appointment date',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(_selectedDate),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (dentistOptions.length > 1) ...[
            _dentistSelector(context, dentistOptions, selectedDentistValue),
            const SizedBox(height: 12),
          ],
          Text(
            'Available time slots',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if ((_availability?.slots ?? const []).isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No available time slots for the selected date. Please choose another date.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (_availability?.slots ?? const []).map((slot) {
                final slotTime = slot['time']?.toString() ?? '';
                final rawSlotLabel = slot['label']?.toString().trim();
                final dentistName =
                    slot['available_dentist_name']?.toString().trim() ?? '';
                final slotLabel = rawSlotLabel == null || rawSlotLabel.isEmpty
                    ? slotTime.isEmpty
                        ? 'Time unavailable'
                        : slotTime
                    : rawSlotLabel;
                final isSelected = _selectedSlot?['time']?.toString() == slot['time']?.toString();
                final isAvailable = _readBool(slot['available']);

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: isAvailable && slotTime.isNotEmpty
                      ? () => setState(() => _selectedSlot = slot)
                      : null,
                  child: Container(
                    width: 104,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.fade(AppTheme.teal, 0.08)
                          : isAvailable
                              ? Colors.white
                              : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.teal
                            : isAvailable
                                ? AppTheme.border
                                : const Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          slotLabel,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color:
                                    isAvailable ? AppTheme.text : AppTheme.muted,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAvailable ? 'Available' : 'Unavailable',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color:
                                    isAvailable ? AppTheme.teal : AppTheme.muted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (isAvailable && dentistName.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            dentistName,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.muted,
                                      fontSize: 10,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
          ),
          if (hasAppointmentDetails) ...[
            const SizedBox(height: 16),
            _PatientRecordStepNotice(
              missingFields: missingFields,
              hasAppointmentDetails: hasAppointmentDetails,
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Next'),
          ),
        ],
      ),
    );
  }
}

class _DentistOption {
  const _DentistOption({
    required this.id,
    required this.label,
  });

  final int id;
  final String label;
}

class _BookingDraft {
  const _BookingDraft({
    required this.clinicId,
    required this.dentistId,
    required this.date,
    required this.time,
    required this.procedure,
    required this.notes,
  });

  final int clinicId;
  final int? dentistId;
  final String date;
  final String time;
  final String procedure;
  final String notes;
}

class _ClinicCard extends StatelessWidget {
  const _ClinicCard({
    required this.clinic,
    required this.isSelected,
    required this.onSelect,
    required this.onView,
  });

  final Clinic clinic;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final imageUrl = clinic.imageUrl;
    final description = clinic.description?.trim();

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onSelect,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.teal : AppTheme.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 118,
              width: double.infinity,
              child: imageUrl == null || imageUrl.isEmpty
                  ? Container(
                      color: AppTheme.fade(AppTheme.teal, 0.1),
                      child: const Icon(Icons.local_hospital_outlined,
                          color: AppTheme.teal, size: 36),
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppTheme.fade(AppTheme.teal, 0.1),
                        child: const Icon(Icons.local_hospital_outlined,
                            color: AppTheme.teal, size: 36),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          clinic.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (isSelected)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.teal,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('Selected',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              )),
                        )
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, 
                          color: AppTheme.muted, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          clinic.city ?? clinic.address ?? 'Location not specified',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppTheme.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (clinic.phone != null) ...[
                        Icon(Icons.phone_outlined, 
                            color: AppTheme.muted, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          clinic.phone!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppTheme.muted),
                        ),
                      ],
                      if (clinic.phone != null && clinic.email != null) 
                        const SizedBox(width: 16),
                      if (clinic.email != null) ...[
                        Icon(Icons.email_outlined, 
                            color: AppTheme.muted, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            clinic.email!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppTheme.muted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description != null && description.isNotEmpty
                        ? description
                        : 'Modern dental clinic with comprehensive services and experienced staff.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppTheme.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onView,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('View Details'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: onSelect,
                          style: FilledButton.styleFrom(
                            backgroundColor: isSelected ? AppTheme.teal : null,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(isSelected ? 'Selected' : 'Choose Clinic'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientRecordStepNotice extends StatelessWidget {
  const _PatientRecordStepNotice({
    required this.missingFields,
    required this.hasAppointmentDetails,
  });

  final List<String> missingFields;
  final bool hasAppointmentDetails;

  @override
  Widget build(BuildContext context) {
    final title = hasAppointmentDetails
        ? 'Next: patient information record'
        : 'Patient information record comes next';
    final message = hasAppointmentDetails
        ? 'Save your patient information record to complete this booking.'
        : 'Choose a clinic and time slot first. Then complete your patient information record before the booking is completed.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF92400E),
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF92400E),
                  height: 1.45,
                ),
          ),
          if (missingFields.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Missing: ${missingFields.join(', ')}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: const Color(0xFF92400E)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClinicInfoRow extends StatelessWidget {
  const _ClinicInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.teal, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
