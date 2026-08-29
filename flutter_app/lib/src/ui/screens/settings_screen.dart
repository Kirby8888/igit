import 'package:flutter/material.dart';

import '../../models/portal_settings.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  PortalSettings? _settings;
  bool _loading = true;
  bool _isFromCache = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final token = widget.authStore.token;
      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() {
          _message = 'Your session expired. Please log in again.';
          _loading = false;
        });
        return;
      }

      final result = await widget.authStore.api.fetchSettings(token);
      if (!mounted) return;
      setState(() {
        _settings = result.data;
        _isFromCache = result.isFromCache;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _update({
    bool? emailAppointments,
    bool? emailBilling,
    bool? marketingOptIn,
  }) async {
    final payload = {
      'notification_preferences': {
        'email_appointments':
            emailAppointments ?? _settings?.emailAppointments ?? false,
        'email_billing': emailBilling ?? _settings?.emailBilling ?? false,
        'email_treatment_reminders': true,
        'sms_appointments': false,
        'sms_billing': false,
      },
      'privacy_settings': {
        'share_data_with_research': false,
        'allow_marketing_communications':
            marketingOptIn ?? _settings?.marketingOptIn ?? false,
      },
    };

    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() => _message = 'Your session expired. Please log in again.');
      return;
    }

    try {
      final updated = await widget.authStore.api.updateSettings(token, payload);
      if (!mounted) return;
      setState(() {
        _settings = updated;
        _isFromCache = false;
        _message = 'Settings updated successfully.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _message = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Unable to update settings right now.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    final message = _message;

    if (_loading || settings == null) {
      return Scaffold(
        body: Center(
          child: message == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message, textAlign: TextAlign.center),
                ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isFromCache) ...[
            const _OfflineNotice(
              message:
                  'These settings are from the last successful sync on this device.',
            ),
            const SizedBox(height: 12),
          ],
          SwitchListTile(
            value: settings.emailAppointments,
            onChanged: (value) => _update(emailAppointments: value),
            title: const Text('Email appointment updates'),
          ),
          SwitchListTile(
            value: settings.emailBilling,
            onChanged: (value) => _update(emailBilling: value),
            title: const Text('Email billing updates'),
          ),
          SwitchListTile(
            value: settings.marketingOptIn,
            onChanged: (value) => _update(marketingOptIn: value),
            title: const Text('Marketing messages'),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message),
            ),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
