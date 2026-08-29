import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    final Color foregroundColor;

    switch (status) {
      case 'completed':
        backgroundColor = Colors.green.shade100;
        foregroundColor = Colors.green.shade800;
        break;
      case 'confirmed':
        backgroundColor = Colors.blue.shade100;
        foregroundColor = Colors.blue.shade800;
        break;
      case 'pending':
        backgroundColor = Colors.orange.shade100;
        foregroundColor = Colors.orange.shade800;
        break;
      case 'cancelled':
        backgroundColor = Colors.red.shade100;
        foregroundColor = Colors.red.shade800;
        break;
      case 'no_show':
        backgroundColor = Colors.grey.shade200;
        foregroundColor = Colors.red.shade900;
        break;
      case 'in_progress':
        backgroundColor = Colors.indigo.shade100;
        foregroundColor = Colors.indigo.shade800;
        break;
      default:
        backgroundColor = AppTheme.border;
        foregroundColor = AppTheme.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}
