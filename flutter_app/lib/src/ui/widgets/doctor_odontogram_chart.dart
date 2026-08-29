import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class DoctorOdontogramChart extends StatelessWidget {
  const DoctorOdontogramChart({
    super.key,
    required this.onEditChart,
    required this.onToothSelected,
    this.marks = const <String, List<ToothChartMark>>{},
    this.title = 'Dental Chart',
    this.subtitle,
    this.editLabel = 'Edit Chart',
  });

  final VoidCallback onEditChart;
  final ValueChanged<String> onToothSelected;
  final Map<String, List<ToothChartMark>> marks;
  final String title;
  final String? subtitle;
  final String editLabel;

  static const _upperTemporaryRight = ['55', '54', '53', '52', '51'];
  static const _upperTemporaryLeft = ['61', '62', '63', '64', '65'];
  static const _upperPermanentRight = [
    '18',
    '17',
    '16',
    '15',
    '14',
    '13',
    '12',
    '11',
  ];
  static const _upperPermanentLeft = [
    '21',
    '22',
    '23',
    '24',
    '25',
    '26',
    '27',
    '28',
  ];
  static const _lowerPermanentRight = [
    '48',
    '47',
    '46',
    '45',
    '44',
    '43',
    '42',
    '41',
  ];
  static const _lowerPermanentLeft = [
    '31',
    '32',
    '33',
    '34',
    '35',
    '36',
    '37',
    '38',
  ];
  static const _lowerTemporaryRight = ['85', '84', '83', '82', '81'];
  static const _lowerTemporaryLeft = ['71', '72', '73', '74', '75'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                        ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onEditChart,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(editLabel),
                ),
              ],
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.muted,
                    ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: 1120,
              child: Column(
                children: [
                  const _SideLabels(),
                  const SizedBox(height: 6),
                  _ChartBandLabel(
                    text: 'Temporary Teeth',
                    leftIndent: _temporaryLeftIndent,
                  ),
                  const SizedBox(height: 8),
                  _ToothRow(
                    rightTeeth: _upperTemporaryRight,
                    leftTeeth: _upperTemporaryLeft,
                    labelPosition: _LabelPosition.bottom,
                    marks: marks,
                    onToothSelected: onToothSelected,
                  ),
                  const SizedBox(height: 14),
                  _ChartBandLabel(
                    text: 'Permanent Teeth - Upper',
                    leftIndent: _permanentLeftIndent,
                  ),
                  const SizedBox(height: 8),
                  _ToothRow(
                    rightTeeth: _upperPermanentRight,
                    leftTeeth: _upperPermanentLeft,
                    labelPosition: _LabelPosition.bottom,
                    marks: marks,
                    onToothSelected: onToothSelected,
                  ),
                  const SizedBox(height: 18),
                  const _DashedDivider(),
                  const SizedBox(height: 18),
                  _ChartBandLabel(
                    text: 'Permanent Teeth - Lower',
                    leftIndent: _permanentLeftIndent,
                  ),
                  const SizedBox(height: 8),
                  _ToothRow(
                    rightTeeth: _lowerPermanentRight,
                    leftTeeth: _lowerPermanentLeft,
                    labelPosition: _LabelPosition.top,
                    marks: marks,
                    onToothSelected: onToothSelected,
                  ),
                  const SizedBox(height: 14),
                  _ChartBandLabel(
                    text: 'Temporary Teeth',
                    leftIndent: _temporaryLeftIndent,
                  ),
                  const SizedBox(height: 8),
                  _ToothRow(
                    rightTeeth: _lowerTemporaryRight,
                    leftTeeth: _lowerTemporaryLeft,
                    labelPosition: _LabelPosition.top,
                    marks: marks,
                    onToothSelected: onToothSelected,
                  ),
                  const SizedBox(height: 10),
                  const _SideLabels(),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _Legend(),
          ),
        ],
      ),
    );
  }
}

class ToothChartMark {
  const ToothChartMark({
    required this.code,
    required this.color,
  });

  final String code;
  final Color color;
}

const double _toothSize = 38;
const double _toothGap = 10;
const double _midGap = 52;
const double _temporaryLeftIndent = (_toothSize + _toothGap) * 3;
const double _permanentLeftIndent = 0;

enum _LabelPosition { top, bottom }

class _SideLabels extends StatelessWidget {
  const _SideLabels();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: const Color(0xFF94A3B8),
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        );

    return Row(
      children: [
        Text('RIGHT', style: style),
        const Spacer(),
        Text('LEFT', style: style),
      ],
    );
  }
}

class _ChartBandLabel extends StatelessWidget {
  const _ChartBandLabel({
    required this.text,
    required this.leftIndent,
  });

  final String text;
  final double leftIndent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: leftIndent),
      child: Center(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF047857),
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
        ),
      ),
    );
  }
}

class _ToothRow extends StatelessWidget {
  const _ToothRow({
    required this.rightTeeth,
    required this.leftTeeth,
    required this.labelPosition,
    required this.marks,
    required this.onToothSelected,
  });

  final List<String> rightTeeth;
  final List<String> leftTeeth;
  final _LabelPosition labelPosition;
  final Map<String, List<ToothChartMark>> marks;
  final ValueChanged<String> onToothSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final tooth in rightTeeth) ...[
          _ToothTile(
            number: tooth,
            marks: marks[tooth],
            labelPosition: labelPosition,
            onTap: () => onToothSelected(tooth),
          ),
          const SizedBox(width: _toothGap),
        ],
        const SizedBox(width: _midGap - _toothGap),
        for (final tooth in leftTeeth) ...[
          _ToothTile(
            number: tooth,
            marks: marks[tooth],
            labelPosition: labelPosition,
            onTap: () => onToothSelected(tooth),
          ),
          if (tooth != leftTeeth.last) const SizedBox(width: _toothGap),
        ],
      ],
    );
  }
}

class _ToothTile extends StatelessWidget {
  const _ToothTile({
    required this.number,
    required this.labelPosition,
    required this.onTap,
    this.marks,
  });

  final String number;
  final List<ToothChartMark>? marks;
  final _LabelPosition labelPosition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final marks = this.marks ?? const <ToothChartMark>[];
    final primaryMark = marks.isEmpty ? null : marks.first;
    final label = Text(
      number,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.muted,
            fontWeight: FontWeight.w700,
          ),
    );
    final toothBox = InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        width: _toothSize,
        height: _toothSize,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: primaryMark == null
                ? const Color(0xFFCBD5E1)
                : primaryMark.color,
            width: primaryMark == null ? 1.4 : 2,
          ),
        ),
        alignment: Alignment.center,
        child: marks.isEmpty
            ? const SizedBox.shrink()
            : Wrap(
                alignment: WrapAlignment.center,
                spacing: 2,
                runSpacing: 2,
                children: marks.take(3).map((mark) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: mark.color,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      mark.code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }).toList(),
              ),
      ),
    );

    return SizedBox(
      width: _toothSize,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: labelPosition == _LabelPosition.top
            ? [label, const SizedBox(height: 6), toothBox]
            : [toothBox, const SizedBox(height: 6), label],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedLinePainter(),
      child: const SizedBox(width: double.infinity, height: 1),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 6.0;
    const dashGap = 5.0;
    final paint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1;

    var startX = 0.0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Legend extends StatelessWidget {
  const _Legend();

  final List<_LegendItem> items = const [
    _LegendItem('present', 'Present Tooth', Color(0xFF059669)),
    _LegendItem('D', 'Decayed', Color(0xFFDC2626)),
    _LegendItem('M', 'Missing due to Caries', Color(0xFF7C3AED)),
    _LegendItem('MO', 'Missing due to Other Causes', Color(0xFF9333EA)),
    _LegendItem('Im', 'Impacted', Color(0xFFEA580C)),
    _LegendItem('Sp', 'Supernumerary', Color(0xFFD97706)),
    _LegendItem('Rf', 'Root Fragment', Color(0xFF78716C)),
    _LegendItem('Un', 'Unerupted', Color(0xFF6B7280)),
    _LegendItem('Am', 'Amalgam Filling', Color(0xFF1D4ED8)),
    _LegendItem('Co', 'Composite Filling', Color(0xFF2563EB)),
    _LegendItem('JC', 'Jacket Crown', Color(0xFF0E7490)),
    _LegendItem('Ab', 'Abutment', Color(0xFF0891B2)),
    _LegendItem('Att', 'Attachment', Color(0xFF0284C7)),
    _LegendItem('P', 'Pontic', Color(0xFF6366F1)),
    _LegendItem('In', 'Inlay', Color(0xFF8B5CF6)),
    _LegendItem('Imp', 'Implant', Color(0xFFA855F7)),
    _LegendItem('S', 'Sealants', Color(0xFF22C55E)),
    _LegendItem('Rm', 'Removable Denture', Color(0xFFF59E0B)),
    _LegendItem('X', 'Extraction (Caries)', Color(0xFFEF4444)),
    _LegendItem('XO', 'Extraction (Other)', Color(0xFFF97316)),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: items
          .map(
            (item) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: item.code,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: ' - ${item.label}'),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                        letterSpacing: 0,
                      ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }
}

class _LegendItem {
  const _LegendItem(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;
}
