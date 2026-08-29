import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/doctor_appointment.dart';
import '../../models/doctor_treatment.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';

class DoctorTreatmentFormScreen extends StatefulWidget {
  const DoctorTreatmentFormScreen({
    super.key,
    required this.authStore,
    required this.appointment,
    this.initialToothNumbers = const [],
    this.treatment,
  });

  final DoctorAuthStore authStore;
  final DoctorAppointment appointment;
  final List<String> initialToothNumbers;
  final DoctorTreatment? treatment;

  @override
  State<DoctorTreatmentFormScreen> createState() =>
      _DoctorTreatmentFormScreenState();
}

class _DoctorTreatmentFormScreenState extends State<DoctorTreatmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _procedureController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _toothNumbersController = TextEditingController();
  final _feeController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  DateTime _treatmentDate = DateUtils.dateOnly(DateTime.now());
  String _status = 'planned';
  bool _isSaving = false;
  String? _message;
  bool _isError = false;

  List<Map<String, dynamic>> _services = [];
  bool _loadingServices = true;
  int? _selectedServiceId;

  bool get _isEditMode => widget.treatment != null;

  @override
  void initState() {
    super.initState();
    final t = widget.treatment;
    if (t != null) {
      _procedureController.text = t.procedure ?? '';
      _diagnosisController.text = t.diagnosis ?? '';
      _toothNumbersController.text = t.toothNumbers.join(', ');
      _feeController.text = t.fee.toStringAsFixed(2);
      _notesController.text = t.notes ?? '';
      _status = t.status.isNotEmpty ? t.status : 'planned';
      final parsed = DateTime.tryParse(t.treatmentDate);
      if (parsed != null) _treatmentDate = DateUtils.dateOnly(parsed);
    } else {
      _procedureController.text = widget.appointment.procedure ?? '';
      _notesController.text = widget.appointment.notes ?? '';
      _toothNumbersController.text = widget.initialToothNumbers.join(', ');
    }
    _loadServices();
  }

  @override
  void dispose() {
    _procedureController.dispose();
    _diagnosisController.dispose();
    _toothNumbersController.dispose();
    _feeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() => _loadingServices = false);
      return;
    }
    try {
      final services = await widget.authStore.api.fetchServices(token);
      if (!mounted) return;
      setState(() {
        _services = services;
        _loadingServices = false;
        // Try to match existing procedure text to a service by name
        if (_procedureController.text.isNotEmpty) {
          final name = _procedureController.text.toLowerCase();
          for (final s in services) {
            if ((s['name'] as String?)?.toLowerCase() == name) {
              _selectedServiceId = (s['id'] as num?)?.toInt();
              break;
            }
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingServices = false);
    }
  }

  Future<void> _pickTreatmentDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _treatmentDate,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (!mounted || picked == null) return;
    setState(() => _treatmentDate = DateUtils.dateOnly(picked));
  }

  Future<void> _save() async {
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

    if (!_isEditMode) {
      final patientId = widget.appointment.patientDatabaseId;
      if (patientId == null || patientId <= 0) {
        setState(() {
          _message = 'This appointment does not include a patient record id.';
          _isError = true;
        });
        return;
      }
    }

    final fee = double.tryParse(_feeController.text.trim());
    if (fee == null || fee < 0) {
      setState(() {
        _message = 'Enter a valid treatment fee.';
        _isError = true;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
      _isError = false;
    });

    final payload = {
      'treatment_date': _formatDate(_treatmentDate),
      'procedure': _procedureController.text.trim(),
      if (_selectedServiceId != null) 'service_id': _selectedServiceId,
      'diagnosis': _diagnosisController.text.trim(),
      'tooth_numbers': _toothNumbers(),
      'fee': fee,
      'status': _status,
      'notes': _notesController.text.trim(),
    };

    try {
      if (_isEditMode) {
        await widget.authStore.api.updateTreatment(
          token: token,
          treatmentId: widget.treatment!.id,
          payload: payload,
        );
      } else {
        await widget.authStore.api.createTreatment(
          token: token,
          patientId: widget.appointment.patientDatabaseId!,
          appointmentId: widget.appointment.id,
          payload: payload,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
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
        _message =
            'Unable to ${_isEditMode ? 'update' : 'add'} the treatment right now.';
        _isError = true;
        _isSaving = false;
      });
    }
  }

  List<String> _toothNumbers() {
    return _toothNumbersController.text
        .split(RegExp(r'[\s,]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Widget _buildProcedureField() {
    if (_loadingServices) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      );
    }

    if (_services.isNotEmpty) {
      return DropdownButtonFormField<int>(
        value: _selectedServiceId,
        decoration: const InputDecoration(labelText: 'Procedure *'),
        isExpanded: true,
        hint: _procedureController.text.isNotEmpty
            ? Text(
                _procedureController.text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.grey),
              )
            : const Text('Select a procedure'),
        items: _services.map((service) {
          final id = (service['id'] as num?)?.toInt() ?? 0;
          final name = service['name'] as String? ?? 'Unknown';
          return DropdownMenuItem<int>(value: id, child: Text(name));
        }).toList(),
        onChanged: (id) {
          if (id == null) return;
          final service = _services.firstWhere(
            (s) => (s['id'] as num?)?.toInt() == id,
            orElse: () => {},
          );
          setState(() {
            _selectedServiceId = id;
            _procedureController.text = service['name'] as String? ?? '';
            final rawPrice =
                service['price'] ?? service['fee'] ?? service['cost'];
            if (rawPrice != null) {
              _feeController.text =
                  (rawPrice as num).toDouble().toStringAsFixed(2);
            }
          });
        },
        validator: (value) {
          if (value == null && _procedureController.text.trim().isEmpty) {
            return 'Please select a procedure.';
          }
          return null;
        },
      );
    }

    return _Input(
      controller: _procedureController,
      label: 'Procedure *',
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Procedure is required.' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;

    return Scaffold(
      appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Treatment' : 'Add Treatment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Header(appointment: widget.appointment),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Treatment Details',
              child: Column(
                children: [
                  _DateField(
                    label: 'Treatment date',
                    value: _formatDate(_treatmentDate),
                    onTap: _pickTreatmentDate,
                  ),
                  const SizedBox(height: 12),
                  _buildProcedureField(),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _diagnosisController,
                    label: 'Diagnosis',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _toothNumbersController,
                    label: 'Tooth numbers',
                    hintText: 'Example: 11, 12, 21',
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _feeController,
                    label: 'Fee',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 12),
                  _StatusChoice(
                    value: _status,
                    onChanged: (value) => setState(() => _status = value),
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _notesController,
                    label: 'Treatment notes',
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              _StatusNotice(message: message, isError: _isError),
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
                  : Text(_isEditMode ? 'Update Treatment' : 'Save Treatment'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.appointment});

  final DoctorAppointment appointment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appointment.patientName ?? 'Patient',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            appointment.appointmentNo,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.label,
    this.hintText,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final int maxLines;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, hintText: hintText),
      validator: validator,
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
  final String value;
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
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}

class _StatusChoice extends StatelessWidget {
  const _StatusChoice({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      _ChoiceOption('planned', 'Planned'),
      _ChoiceOption('in_progress', 'In progress'),
      _ChoiceOption('completed', 'Completed'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status',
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
            final selected = option.value == value;
            return ChoiceChip(
              label: Text(option.label),
              selected: selected,
              onSelected: (_) => onChanged(option.value),
              selectedColor: AppTheme.fade(AppTheme.teal, 0.14),
              side: BorderSide(
                color: selected ? AppTheme.teal : AppTheme.border,
              ),
              labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: selected ? AppTheme.teal : AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _ChoiceOption {
  const _ChoiceOption(this.value, this.label);

  final String value;
  final String label;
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

String _formatDate(DateTime date) {
  return DateUtils.dateOnly(date).toIso8601String().split('T').first;
}
