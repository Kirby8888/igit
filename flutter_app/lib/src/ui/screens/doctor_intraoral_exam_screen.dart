import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/doctor_appointment.dart';
import '../../models/doctor_intraoral_examination.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';
import '../widgets/doctor_odontogram_chart.dart';

class DoctorIntraoralExamScreen extends StatefulWidget {
  const DoctorIntraoralExamScreen({
    super.key,
    required this.authStore,
    required this.appointment,
  });

  final DoctorAuthStore authStore;
  final DoctorAppointment appointment;

  @override
  State<DoctorIntraoralExamScreen> createState() =>
      _DoctorIntraoralExamScreenState();
}

class _DoctorIntraoralExamScreenState extends State<DoctorIntraoralExamScreen> {
  final _formKey = GlobalKey<FormState>();
  final _chiefComplaintController = TextEditingController();
  final _oralHygieneController = TextEditingController();
  final _gingivaController = TextEditingController();
  final _mucosaController = TextEditingController();
  final _tongueController = TextEditingController();
  final _palateController = TextEditingController();
  final _floorOfMouthController = TextEditingController();
  final _occlusionController = TextEditingController();
  final _cariesController = TextEditingController();
  final _calculusController = TextEditingController();
  final _periodontalController = TextEditingController();
  final _classMolarController = TextEditingController();
  final _applianceOthersController = TextEditingController();
  final _remarksController = TextEditingController();

  DateTime _examDate = DateUtils.dateOnly(DateTime.now());
  int? _existingExamId;
  Map<String, List<String>> _toothConditions = const <String, List<String>>{};
  bool _gingivitis = false;
  bool _earlyPeriodontitis = false;
  bool _moderatePeriodontitis = false;
  bool _advancedPeriodontitis = false;
  bool _overjet = false;
  bool _overbite = false;
  bool _midlineDeviation = false;
  bool _crossbite = false;
  bool _orthodontic = false;
  bool _stayplate = false;
  bool _clenching = false;
  bool _clicking = false;
  bool _trismus = false;
  bool _muscleSpasm = false;
  bool _isLoadingExisting = true;
  bool _isSaving = false;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _loadExistingExam();
  }

  @override
  void dispose() {
    _chiefComplaintController.dispose();
    _oralHygieneController.dispose();
    _gingivaController.dispose();
    _mucosaController.dispose();
    _tongueController.dispose();
    _palateController.dispose();
    _floorOfMouthController.dispose();
    _occlusionController.dispose();
    _cariesController.dispose();
    _calculusController.dispose();
    _periodontalController.dispose();
    _classMolarController.dispose();
    _applianceOthersController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickExamDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );

    if (!mounted || picked == null) return;
    setState(() => _examDate = DateUtils.dateOnly(picked));
  }

  Future<void> _loadExistingExam() async {
    final token = widget.authStore.token;
    final patientId = widget.appointment.patientDatabaseId;

    if (token == null || token.isEmpty || patientId == null || patientId <= 0) {
      if (!mounted) return;
      setState(() => _isLoadingExisting = false);
      return;
    }

    try {
      final exam = await widget.authStore.api.fetchIntraoralExamination(
        token: token,
        patientId: patientId,
      );

      if (!mounted) return;
      setState(() {
        if (exam != null) {
          _applyExam(exam);
          _message = 'Loaded the patient\'s saved intraoral examination.';
          _isError = false;
        }
        _isLoadingExisting = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to load the saved intraoral exam. ${error.message}';
        _isError = true;
        _isLoadingExisting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Unable to load the saved intraoral exam right now.';
        _isError = true;
        _isLoadingExisting = false;
      });
    }
  }

  void _applyExam(DoctorIntraoralExamination exam) {
    _existingExamId = exam.id > 0 ? exam.id : null;
    _examDate = _parseDate(exam.examinationDate) ?? _examDate;
    _chiefComplaintController.text = exam.chiefComplaint ?? '';
    _oralHygieneController.text = exam.oralHygiene ?? '';
    _gingivaController.text = exam.gingiva ?? '';
    _mucosaController.text = exam.mucosa ?? '';
    _tongueController.text = exam.tongue ?? '';
    _palateController.text = exam.palate ?? '';
    _floorOfMouthController.text = exam.floorOfMouth ?? '';
    _occlusionController.text = exam.occlusion ?? '';
    _cariesController.text = exam.caries ?? '';
    _calculusController.text = exam.calculus ?? '';
    _periodontalController.text = exam.periodontalScreening ?? '';
    _gingivitis = exam.gingivitis;
    _earlyPeriodontitis = exam.earlyPeriodontitis;
    _moderatePeriodontitis = exam.moderatePeriodontitis;
    _advancedPeriodontitis = exam.advancedPeriodontitis;
    _classMolarController.text = exam.classMolar ?? '';
    _overjet = exam.overjet;
    _overbite = exam.overbite;
    _midlineDeviation = exam.midlineDeviation;
    _crossbite = exam.crossbite;
    _orthodontic = exam.orthodontic;
    _stayplate = exam.stayplate;
    _applianceOthersController.text = exam.applianceOthers ?? '';
    _clenching = exam.clenching;
    _clicking = exam.clicking;
    _trismus = exam.trismus;
    _muscleSpasm = exam.muscleSpasm;
    _remarksController.text = exam.remarks ?? '';
    _toothConditions = Map<String, List<String>>.fromEntries(
      exam.toothConditions.entries.map(
        (entry) => MapEntry(entry.key, List<String>.from(entry.value)),
      ),
    );
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final token = widget.authStore.token;
    final patientId = widget.appointment.patientDatabaseId;
    if (token == null || token.isEmpty) {
      setState(() {
        _message = 'Your session expired. Please log in again.';
        _isError = true;
      });
      return;
    }

    if (patientId == null || patientId <= 0) {
      setState(() {
        _message = 'This appointment does not include a patient record id.';
        _isError = true;
      });
      return;
    }

    if (!_hasAnyFinding()) {
      setState(() {
        _message = 'Enter at least one intraoral examination finding.';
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
      await widget.authStore.api.createIntraoralExamination(
        token: token,
        patientId: patientId,
        appointmentId: widget.appointment.id,
        examinationId: _existingExamId,
        payload: {
          'examination_date': _formatDate(_examDate),
          'chief_complaint': _chiefComplaintController.text.trim(),
          'oral_hygiene': _oralHygieneController.text.trim(),
          'gingiva': _gingivaController.text.trim(),
          'mucosa': _mucosaController.text.trim(),
          'tongue': _tongueController.text.trim(),
          'palate': _palateController.text.trim(),
          'floor_of_mouth': _floorOfMouthController.text.trim(),
          'occlusion_notes': _occlusionController.text.trim(),
          'caries': _cariesController.text.trim(),
          'calculus': _calculusController.text.trim(),
          'periodontal_screening': _periodontalController.text.trim(),
          'periodontal': {
            'gingivitis': _gingivitis,
            'early_periodontitis': _earlyPeriodontitis,
            'moderate_periodontitis': _moderatePeriodontitis,
            'advanced_periodontitis': _advancedPeriodontitis,
            'notes': _periodontalController.text.trim(),
          },
          'periodontal_screening_details': {
            'gingivitis': _gingivitis,
            'early_periodontitis': _earlyPeriodontitis,
            'moderate_periodontitis': _moderatePeriodontitis,
            'advanced_periodontitis': _advancedPeriodontitis,
            'notes': _periodontalController.text.trim(),
          },
          'occlusion': {
            'class_molar': _classMolarController.text.trim(),
            'overjet': _overjet,
            'overbite': _overbite,
            'midline_deviation': _midlineDeviation,
            'crossbite': _crossbite,
          },
          'appliances': {
            'orthodontic': _orthodontic,
            'stayplate': _stayplate,
            'others': _applianceOthersController.text.trim(),
          },
          'tmd': {
            'clenching': _clenching,
            'clicking': _clicking,
            'trismus': _trismus,
            'muscle_spasm': _muscleSpasm,
          },
          'remarks': _remarksController.text.trim(),
          'tooth_chart': _toothConditions,
          'tooth_conditions': _toothConditions,
        },
      );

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
        _message = 'Unable to save the intraoral examination right now.';
        _isError = true;
        _isSaving = false;
      });
    }
  }

  bool _hasAnyFinding() {
    return [
          _chiefComplaintController,
          _oralHygieneController,
          _gingivaController,
          _mucosaController,
          _tongueController,
          _palateController,
          _floorOfMouthController,
          _occlusionController,
          _cariesController,
          _calculusController,
          _periodontalController,
          _classMolarController,
          _applianceOthersController,
          _remarksController,
        ].any((controller) => controller.text.trim().isNotEmpty) ||
        _gingivitis ||
        _earlyPeriodontitis ||
        _moderatePeriodontitis ||
        _advancedPeriodontitis ||
        _overjet ||
        _overbite ||
        _midlineDeviation ||
        _crossbite ||
        _orthodontic ||
        _stayplate ||
        _clenching ||
        _clicking ||
        _trismus ||
        _muscleSpasm ||
        _toothConditions.isNotEmpty;
  }

  Map<String, List<ToothChartMark>> _chartMarks() {
    return _toothConditions.map((tooth, codes) {
      return MapEntry(
        tooth,
        codes.map(_markForCode).whereType<ToothChartMark>().toList(),
      );
    })
      ..removeWhere((_, marks) => marks.isEmpty);
  }

  Future<void> _selectToothConditions(String toothNumber) async {
    final selected =
        Set<String>.from(_toothConditions[toothNumber] ?? const []);
    final updated = await showModalBottomSheet<Set<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                shrinkWrap: true,
                children: [
                  Text(
                    'Tooth $toothNumber',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select all conditions that apply.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.muted,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _conditionOptions.map((option) {
                      final isSelected = selected.contains(option.code);
                      return FilterChip(
                        label: Text('${option.code} - ${option.label}'),
                        selected: isSelected,
                        selectedColor: AppTheme.fade(option.color, 0.18),
                        side: BorderSide(
                          color: isSelected ? option.color : AppTheme.border,
                        ),
                        onSelected: (_) {
                          setSheetState(() {
                            if (isSelected) {
                              selected.remove(option.code);
                            } else {
                              selected.add(option.code);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(context).pop(<String>{}),
                          child: const Text('Clear Tooth'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(selected),
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (!mounted || updated == null) return;
    setState(() {
      final next = Map<String, List<String>>.from(_toothConditions);
      if (updated.isEmpty) {
        next.remove(toothNumber);
      } else {
        next[toothNumber] = updated.toList()..sort();
      }
      _toothConditions = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;

    return Scaffold(
      appBar: AppBar(title: const Text('Intraoral Examination')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Header(appointment: widget.appointment),
            if (_isLoadingExisting) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            DoctorOdontogramChart(
              title: 'Intraoral Examination - Dental Chart',
              subtitle:
                  'Click on any tooth to mark its condition. Multiple codes per tooth are supported.',
              editLabel: 'Clear Chart',
              marks: _chartMarks(),
              onEditChart: () => setState(
                () => _toothConditions = const <String, List<String>>{},
              ),
              onToothSelected: _selectToothConditions,
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Periodontal Screening',
              child: Column(
                children: [
                  _CheckboxField(
                    label: 'Gingivitis',
                    value: _gingivitis,
                    onChanged: (value) => setState(() => _gingivitis = value),
                  ),
                  _CheckboxField(
                    label: 'Early Periodontitis',
                    value: _earlyPeriodontitis,
                    onChanged: (value) =>
                        setState(() => _earlyPeriodontitis = value),
                  ),
                  _CheckboxField(
                    label: 'Moderate Periodontitis',
                    value: _moderatePeriodontitis,
                    onChanged: (value) =>
                        setState(() => _moderatePeriodontitis = value),
                  ),
                  _CheckboxField(
                    label: 'Advanced Periodontitis',
                    value: _advancedPeriodontitis,
                    onChanged: (value) =>
                        setState(() => _advancedPeriodontitis = value),
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _periodontalController,
                    label: 'Periodontal notes',
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Occlusion',
              child: Column(
                children: [
                  _Input(
                    controller: _classMolarController,
                    label: 'Class (molar)',
                  ),
                  const SizedBox(height: 12),
                  _CheckboxField(
                    label: 'Overjet',
                    value: _overjet,
                    onChanged: (value) => setState(() => _overjet = value),
                  ),
                  _CheckboxField(
                    label: 'Overbite',
                    value: _overbite,
                    onChanged: (value) => setState(() => _overbite = value),
                  ),
                  _CheckboxField(
                    label: 'Midline Deviation',
                    value: _midlineDeviation,
                    onChanged: (value) =>
                        setState(() => _midlineDeviation = value),
                  ),
                  _CheckboxField(
                    label: 'Crossbite',
                    value: _crossbite,
                    onChanged: (value) => setState(() => _crossbite = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Appliances',
              child: Column(
                children: [
                  _CheckboxField(
                    label: 'Orthodontic',
                    value: _orthodontic,
                    onChanged: (value) => setState(() => _orthodontic = value),
                  ),
                  _CheckboxField(
                    label: 'Stayplate',
                    value: _stayplate,
                    onChanged: (value) => setState(() => _stayplate = value),
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _applianceOthersController,
                    label: 'Others',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'TMD',
              child: Column(
                children: [
                  _CheckboxField(
                    label: 'Clenching',
                    value: _clenching,
                    onChanged: (value) => setState(() => _clenching = value),
                  ),
                  _CheckboxField(
                    label: 'Clicking',
                    value: _clicking,
                    onChanged: (value) => setState(() => _clicking = value),
                  ),
                  _CheckboxField(
                    label: 'Trismus',
                    value: _trismus,
                    onChanged: (value) => setState(() => _trismus = value),
                  ),
                  _CheckboxField(
                    label: 'Muscle Spasm',
                    value: _muscleSpasm,
                    onChanged: (value) => setState(() => _muscleSpasm = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Exam Details',
              child: Column(
                children: [
                  _DateField(
                    label: 'Examination date',
                    value: _formatDate(_examDate),
                    onTap: _pickExamDate,
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _chiefComplaintController,
                    label: 'Chief complaint',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _oralHygieneController,
                    label: 'Oral hygiene',
                  ),
                  const SizedBox(height: 12),
                  _Input(controller: _gingivaController, label: 'Gingiva'),
                  const SizedBox(height: 12),
                  _Input(controller: _mucosaController, label: 'Mucosa'),
                  const SizedBox(height: 12),
                  _Input(controller: _tongueController, label: 'Tongue'),
                  const SizedBox(height: 12),
                  _Input(controller: _palateController, label: 'Palate'),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _floorOfMouthController,
                    label: 'Floor of mouth',
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _occlusionController,
                    label: 'Occlusion notes',
                  ),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _cariesController,
                    label: 'Caries findings',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  _Input(controller: _calculusController, label: 'Calculus'),
                  const SizedBox(height: 12),
                  _Input(
                    controller: _remarksController,
                    label: 'Remarks',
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
                  : const Text('Save Examination'),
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
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _CheckboxField extends StatelessWidget {
  const _CheckboxField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (value) => onChanged(value ?? false),
      dense: true,
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.text,
              fontWeight: FontWeight.w600,
            ),
      ),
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

DateTime? _parseDate(String? value) {
  final parsed = DateTime.tryParse(value ?? '');
  return parsed == null ? null : DateUtils.dateOnly(parsed);
}

ToothChartMark? _markForCode(String code) {
  final normalized = code.trim();
  for (final option in _conditionOptions) {
    if (option.code.toLowerCase() == normalized.toLowerCase()) {
      return ToothChartMark(code: option.code, color: option.color);
    }
  }

  if (normalized.isEmpty) return null;
  return ToothChartMark(code: normalized, color: AppTheme.teal);
}

const List<_ConditionOption> _conditionOptions = [
  _ConditionOption('present', 'Present Tooth', Color(0xFF059669)),
  _ConditionOption('D', 'Decayed', Color(0xFFDC2626)),
  _ConditionOption('M', 'Missing due to Caries', Color(0xFF7C3AED)),
  _ConditionOption('MO', 'Missing due to Other Causes', Color(0xFF9333EA)),
  _ConditionOption('Im', 'Impacted', Color(0xFFEA580C)),
  _ConditionOption('Sp', 'Supernumerary', Color(0xFFD97706)),
  _ConditionOption('Rf', 'Root Fragment', Color(0xFF78716C)),
  _ConditionOption('Un', 'Unerupted', Color(0xFF6B7280)),
  _ConditionOption('Am', 'Amalgam Filling', Color(0xFF1D4ED8)),
  _ConditionOption('Co', 'Composite Filling', Color(0xFF2563EB)),
  _ConditionOption('JC', 'Jacket Crown', Color(0xFF0E7490)),
  _ConditionOption('Ab', 'Abutment', Color(0xFF0891B2)),
  _ConditionOption('Att', 'Attachment', Color(0xFF0284C7)),
  _ConditionOption('P', 'Pontic', Color(0xFF6366F1)),
  _ConditionOption('In', 'Inlay', Color(0xFF8B5CF6)),
  _ConditionOption('Imp', 'Implant', Color(0xFFA855F7)),
  _ConditionOption('S', 'Sealants', Color(0xFF22C55E)),
  _ConditionOption('Rm', 'Removable Denture', Color(0xFFF59E0B)),
  _ConditionOption('X', 'Extraction (Caries)', Color(0xFFEF4444)),
  _ConditionOption('XO', 'Extraction (Other)', Color(0xFFF97316)),
];

class _ConditionOption {
  const _ConditionOption(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;
}
