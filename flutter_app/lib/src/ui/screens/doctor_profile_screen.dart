import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/doctor_profile.dart';
import '../../services/api_client.dart';
import '../../services/doctor_auth_store.dart';
import '../widgets/section_card.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key, required this.authStore});

  final DoctorAuthStore authStore;

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _specializationController;
  late final TextEditingController _licenseController;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    final doctor = widget.authStore.doctor;
    _nameController = TextEditingController(text: doctor?.name ?? '');
    _phoneController = TextEditingController(text: doctor?.phone ?? '');
    _specializationController =
        TextEditingController(text: doctor?.specialization ?? '');
    _licenseController =
        TextEditingController(text: doctor?.licenseNumber ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _specializationController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _error = 'Your session expired. Please log in again.';
        _success = null;
      });
      return;
    }

    setState(() {
      _error = null;
      _success = null;
    });

    try {
      final updated = await widget.authStore.api.updateProfile(token, {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'specialization': _specializationController.text.trim(),
        'license_number': _licenseController.text.trim(),
      });

      await widget.authStore.refreshDoctor();
      if (!mounted) return;
      _applyDoctor(updated);
      setState(() => _success = 'Profile updated successfully.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to update your profile right now.');
    }
  }

  void _applyDoctor(DoctorProfile doctor) {
    _nameController.text = doctor.name;
    _phoneController.text = doctor.phone ?? '';
    _specializationController.text = doctor.specialization ?? '';
    _licenseController.text = doctor.licenseNumber ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.authStore.doctor;
    final error = _error;
    final success = _success;

    if (doctor == null) {
      return const Scaffold(
        body: Center(child: Text('Your session expired. Please log in again.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.navy, AppTheme.navy2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.fade(AppTheme.teal, 0.3),
                          border: Border.all(
                              color: AppTheme.fade(Colors.white, 0.2),
                              width: 2),
                        ),
                        child: Center(
                          child: Text(
                            doctor.initials.isNotEmpty ? doctor.initials : 'DR',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doctor.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              doctor.specialization ?? 'Dentist',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppTheme.fade(Colors.white, 0.72),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Email', value: doctor.email),
                      _InfoRow(
                          label: 'Clinic',
                          value: doctor.clinic?.name ?? 'Clinic not assigned'),
                      _InfoRow(
                          label: 'Phone', value: doctor.phone ?? 'Not set'),
                      _InfoRow(
                          label: 'License',
                          value: doctor.licenseNumber ?? 'Not set',
                          isLast: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Professional Details',
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  if (error != null) ...[
                    _Banner(
                        message: error,
                        background: Colors.red.shade50,
                        foreground: Colors.red.shade800),
                    const SizedBox(height: 12),
                  ],
                  if (success != null) ...[
                    _Banner(
                        message: success,
                        background: Colors.green.shade50,
                        foreground: Colors.green.shade800),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Enter your name.'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration:
                        const InputDecoration(labelText: 'Phone number'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _specializationController,
                    decoration:
                        const InputDecoration(labelText: 'Specialization'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _licenseController,
                    decoration:
                        const InputDecoration(labelText: 'License number'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: widget.authStore.isBusy ? null : _save,
                    child: const Text('Save Changes'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label.toUpperCase(),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.text,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.message,
    required this.background,
    required this.foreground,
  });

  final String message;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
