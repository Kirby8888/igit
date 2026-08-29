class DoctorIntraoralExamination {
  const DoctorIntraoralExamination({
    required this.id,
    required this.examinationDate,
    this.chiefComplaint,
    this.oralHygiene,
    this.gingiva,
    this.mucosa,
    this.tongue,
    this.palate,
    this.floorOfMouth,
    this.occlusion,
    this.caries,
    this.calculus,
    this.periodontalScreening,
    this.gingivitis = false,
    this.earlyPeriodontitis = false,
    this.moderatePeriodontitis = false,
    this.advancedPeriodontitis = false,
    this.classMolar,
    this.overjet = false,
    this.overbite = false,
    this.midlineDeviation = false,
    this.crossbite = false,
    this.orthodontic = false,
    this.stayplate = false,
    this.applianceOthers,
    this.clenching = false,
    this.clicking = false,
    this.trismus = false,
    this.muscleSpasm = false,
    this.remarks,
    this.toothConditions = const <String, List<String>>{},
  });

  final int id;
  final String examinationDate;
  final String? chiefComplaint;
  final String? oralHygiene;
  final String? gingiva;
  final String? mucosa;
  final String? tongue;
  final String? palate;
  final String? floorOfMouth;
  final String? occlusion;
  final String? caries;
  final String? calculus;
  final String? periodontalScreening;
  final bool gingivitis;
  final bool earlyPeriodontitis;
  final bool moderatePeriodontitis;
  final bool advancedPeriodontitis;
  final String? classMolar;
  final bool overjet;
  final bool overbite;
  final bool midlineDeviation;
  final bool crossbite;
  final bool orthodontic;
  final bool stayplate;
  final String? applianceOthers;
  final bool clenching;
  final bool clicking;
  final bool trismus;
  final bool muscleSpasm;
  final String? remarks;
  final Map<String, List<String>> toothConditions;

  factory DoctorIntraoralExamination.fromJson(Map<String, dynamic> json) {
    final periodontal = _readMap(json, const [
      'periodontal',
      'periodontal_screening_details',
      'periodontalScreeningDetails',
    ]);
    final occlusion = _readMap(json, const ['occlusion']);
    final appliances = _readMap(json, const ['appliances', 'appliance']);
    final tmd = _readMap(json, const ['tmd', 'tmj']);
    final toothChart = _readAny(json, const [
      'tooth_chart',
      'toothChart',
      'teeth',
      'tooth_conditions',
      'toothConditions',
      'dental_chart',
      'dentalChart',
      'odontogram',
    ]);

    return DoctorIntraoralExamination(
      id: _readInt(json, const ['id']) ?? 0,
      examinationDate: _readString(json, const [
            'examination_date',
            'examinationDate',
            'exam_date',
            'examDate',
            'date',
          ]) ??
          '',
      chiefComplaint: _readString(
        json,
        const ['chief_complaint', 'chiefComplaint'],
      ),
      oralHygiene: _readString(json, const ['oral_hygiene', 'oralHygiene']),
      gingiva: _readString(json, const ['gingiva']),
      mucosa: _readString(json, const ['mucosa']),
      tongue: _readString(json, const ['tongue']),
      palate: _readString(json, const ['palate']),
      floorOfMouth: _readString(
        json,
        const ['floor_of_mouth', 'floorOfMouth'],
      ),
      occlusion: _readString(
        json,
        const ['occlusion_notes', 'occlusionNotes', 'occlusion'],
      ),
      caries: _readString(json, const ['caries']),
      calculus: _readString(json, const ['calculus']),
      periodontalScreening: _readString(
        json,
        const ['periodontal_screening', 'periodontalScreening'],
      ),
      gingivitis: _readBool(
        periodontal ?? json,
        const ['gingivitis'],
      ),
      earlyPeriodontitis: _readBool(
        periodontal ?? json,
        const ['early_periodontitis', 'earlyPeriodontitis'],
      ),
      moderatePeriodontitis: _readBool(
        periodontal ?? json,
        const ['moderate_periodontitis', 'moderatePeriodontitis'],
      ),
      advancedPeriodontitis: _readBool(
        periodontal ?? json,
        const ['advanced_periodontitis', 'advancedPeriodontitis'],
      ),
      classMolar: _readString(
        occlusion ?? json,
        const ['class_molar', 'classMolar', 'molar_class', 'molarClass'],
      ),
      overjet: _readBool(occlusion ?? json, const ['overjet']),
      overbite: _readBool(occlusion ?? json, const ['overbite']),
      midlineDeviation: _readBool(
        occlusion ?? json,
        const ['midline_deviation', 'midlineDeviation'],
      ),
      crossbite: _readBool(occlusion ?? json, const ['crossbite']),
      orthodontic: _readBool(appliances ?? json, const ['orthodontic']),
      stayplate: _readBool(appliances ?? json, const ['stayplate']),
      applianceOthers: _readString(
        appliances ?? json,
        const ['others', 'other', 'appliance_others', 'applianceOthers'],
      ),
      clenching: _readBool(tmd ?? json, const ['clenching']),
      clicking: _readBool(tmd ?? json, const ['clicking']),
      trismus: _readBool(tmd ?? json, const ['trismus']),
      muscleSpasm: _readBool(
        tmd ?? json,
        const ['muscle_spasm', 'muscleSpasm'],
      ),
      remarks: _readString(json, const ['remarks', 'notes']),
      toothConditions: _parseToothConditions(toothChart),
    );
  }

  bool get hasAnyValue {
    return [
          chiefComplaint,
          oralHygiene,
          gingiva,
          mucosa,
          tongue,
          palate,
          floorOfMouth,
          occlusion,
          caries,
          calculus,
          periodontalScreening,
          classMolar,
          applianceOthers,
          remarks,
        ].any((value) => value != null && value.trim().isNotEmpty) ||
        gingivitis ||
        earlyPeriodontitis ||
        moderatePeriodontitis ||
        advancedPeriodontitis ||
        overjet ||
        overbite ||
        midlineDeviation ||
        crossbite ||
        orthodontic ||
        stayplate ||
        clenching ||
        clicking ||
        trismus ||
        muscleSpasm ||
        toothConditions.isNotEmpty;
  }
}

Object? _readAny(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    if (json.containsKey(key)) return json[key];
  }

  return null;
}

Map<String, dynamic>? _readMap(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
  }

  return null;
}

String? _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is Map || value is List) continue;
    final text = value?.toString().trim();
    if (text != null && text.isNotEmpty) {
      return text;
    }
  }

  return null;
}

int? _readInt(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed != null) return parsed;
  }

  return null;
}

bool _readBool(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is bool) return value;
    if (value is num) return value != 0;

    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'true' ||
        normalized == '1' ||
        normalized == 'yes' ||
        normalized == 'on') {
      return true;
    }
  }

  return false;
}

Map<String, List<String>> _parseToothConditions(Object? value) {
  if (value is Map) {
    final result = <String, List<String>>{};
    for (final entry in value.entries) {
      final tooth = entry.key.toString().trim();
      final codes = _codesFromValue(entry.value);
      if (tooth.isNotEmpty && codes.isNotEmpty) {
        result[tooth] = codes;
      }
    }
    return result;
  }

  if (value is List) {
    final result = <String, List<String>>{};
    for (final item in value) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final tooth = _readString(map, const [
        'tooth_number',
        'toothNumber',
        'tooth',
        'number',
      ]);
      final codes = _codesFromValue(
        _readAny(map, const [
          'codes',
          'conditions',
          'condition_codes',
          'conditionCodes',
          'code',
          'condition',
          'status',
        ]),
      );

      if (tooth != null && codes.isNotEmpty) {
        result[tooth] = {...?result[tooth], ...codes}.toList();
      }
    }
    return result;
  }

  return const <String, List<String>>{};
}

List<String> _codesFromValue(Object? value) {
  if (value is List) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();
  }

  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return const <String>[];

  return text
      .split(RegExp(r'[\s,|/]+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toSet()
      .toList();
}
