import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/notification.dart';
import '../../services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, required this.notificationService});

  final NotificationService notificationService;

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  late NotificationSettings _settings;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.notificationService.settings;
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      await widget.notificationService.updateSettings(_settings);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification settings saved successfully'),
            backgroundColor: AppTheme.teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save notification settings'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveSettings,
              child: const Text('Save'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Appointment Notifications'),
          const SizedBox(height: 16),
          _buildSwitchTile(
            title: 'Appointment Reminders',
            subtitle: 'Get notified before your appointments',
            value: _settings.appointmentReminders,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(appointmentReminders: value)),
          ),
          _buildSwitchTile(
            title: 'Appointment Confirmations',
            subtitle: 'Get notified when appointments are confirmed',
            value: _settings.appointmentConfirmations,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(appointmentConfirmations: value)),
          ),
          _buildSwitchTile(
            title: 'Appointment Cancellations',
            subtitle: 'Get notified when appointments are cancelled',
            value: _settings.appointmentCancellations,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(appointmentCancellations: value)),
          ),
          _buildSwitchTile(
            title: 'Appointment Rescheduling',
            subtitle: 'Get notified when appointments are rescheduled',
            value: _settings.appointmentRescheduling,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(appointmentRescheduling: value)),
          ),
          
          const SizedBox(height: 32),
          _buildSectionTitle('Reminder Settings'),
          const SizedBox(height: 16),
          _buildReminderHoursTile(),
          
          const SizedBox(height: 32),
          _buildSectionTitle('General Settings'),
          const SizedBox(height: 16),
          _buildSwitchTile(
            title: 'General Notifications',
            subtitle: 'Receive general app notifications',
            value: _settings.generalNotifications,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(generalNotifications: value)),
          ),
          _buildSwitchTile(
            title: 'Sound',
            subtitle: 'Play sound for notifications',
            value: _settings.soundEnabled,
            onChanged: (value) => setState(() => _settings = _settings.copyWith(soundEnabled: value)),
          ),
          _buildSwitchTile(
            title: 'Vibration',
            subtitle: 'Vibrate for notifications',
            value: _settings.vibrationEnabled,
            onChanged: (value) => setState(() => _settings.copyWith(vibrationEnabled: value)),
          ),
          
          const SizedBox(height: 32),
          _buildInfoCard(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.teal,
          ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
      ),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppTheme.teal,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildReminderHoursTile() {
    final hours = _settings.reminderHoursBefore;
    return ListTile(
      title: Text(
        'Reminder Time',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        'Get notified $hours hour${hours == 1 ? '' : 's'} before appointments',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.fade(AppTheme.teal, 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.teal),
        ),
        child: Text(
          '${hours}h',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.teal,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
      onTap: _showReminderHoursDialog,
      contentPadding: EdgeInsets.zero,
    );
  }

  void _showReminderHoursDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reminder Time'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [1, 2, 6, 12, 24, 48].map((hours) {
            return ListTile(
              title: Text('$hours hour${hours == 1 ? '' : 's'} before'),
              trailing: Icon(
                _settings.reminderHoursBefore == hours 
                    ? Icons.radio_button_checked 
                    : Icons.radio_button_unchecked,
                color: _settings.reminderHoursBefore == hours 
                    ? AppTheme.teal 
                    : AppTheme.muted,
              ),
              onTap: () {
                setState(() => _settings = _settings.copyWith(reminderHoursBefore: hours));
                Navigator.of(context).pop();
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppTheme.teal, size: 20),
              const SizedBox(width: 8),
              Text(
                'About Notifications',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.teal,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Notifications help you stay updated with your appointments and clinic information. You can customize which notifications you receive and when you receive them.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
          ),
        ],
      ),
    );
  }
}
