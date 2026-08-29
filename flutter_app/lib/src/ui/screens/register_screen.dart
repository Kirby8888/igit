import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/clinic.dart';
import '../../models/google_auth_profile.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();

  List<Clinic> _clinics = const [];
  GoogleAuthProfile? _googleProfile;
  Clinic? _selectedClinic;
  String _gender = 'male';
  DateTime? _birthDate;
  String? _error;
  bool _acceptedPrivacy = true;
  bool _loadingClinics = true;

  @override
  void initState() {
    super.initState();
    _loadClinics();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _passwordConfirmationController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadClinics() async {
    try {
      final clinicsResult = await widget.authStore.api.fetchClinics();
      final clinics = clinicsResult.data;
      if (!mounted) return;
      setState(() {
        _clinics = clinics;
        _selectedClinic = clinics.isNotEmpty ? clinics.first : null;
        _loadingClinics = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingClinics = false);
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final result = await showDatePicker(
      context: context,
      initialDate: DateUtils.dateOnly(DateTime(now.year - 18)),
      firstDate: DateUtils.dateOnly(DateTime(1900)),
      lastDate: now,
    );

    if (!mounted || result == null) return;
    setState(() => _birthDate = DateUtils.dateOnly(result));
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final birthDate = _birthDate;
    final googleProfile = _googleProfile;

    if (birthDate == null) {
      setState(() => _error = 'Date of birth is required.');
      return;
    }
    if (!_acceptedPrivacy) {
      setState(
          () => _error = 'You must accept the privacy agreement to continue.');
      return;
    }

    setState(() => _error = null);

    try {
      await widget.authStore.register({
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'date_of_birth': birthDate.toIso8601String().split('T').first,
        'gender': _gender,
        'city': _cityController.text.trim(),
        'address': _addressController.text.trim(),
        'clinic_id': _selectedClinic?.id,
        'privacy_agreement': _acceptedPrivacy,
        if (googleProfile != null)
          'google_access_token': googleProfile.accessToken,
        if (googleProfile == null) 'password': _passwordController.text,
        if (googleProfile == null)
          'password_confirmation': _passwordConfirmationController.text,
      });

      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error =
          'Unable to create your account right now. Please try again.');
    }
  }

  Future<void> _connectGoogle() async {
    setState(() => _error = null);

    try {
      final googleProfile =
          await widget.authStore.getGoogleRegistrationProfile();
      if (!mounted) return;

      setState(() {
        _googleProfile = googleProfile;
        _firstNameController.text = googleProfile.firstName.isNotEmpty
            ? googleProfile.firstName
            : _firstNameController.text;
        _lastNameController.text = googleProfile.lastName.isNotEmpty
            ? googleProfile.lastName
            : _lastNameController.text;
        _emailController.text = googleProfile.email;
        _passwordController.clear();
        _passwordConfirmationController.clear();
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error =
          'Google registration could not be started right now. Please try again.');
    }
  }

  void _disconnectGoogle() {
    setState(() {
      _googleProfile = null;
      _passwordController.clear();
      _passwordConfirmationController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final googleProfile = _googleProfile;
    final googleDisplayName = googleProfile?.displayName?.trim();
    final googleAccountLabel =
        googleDisplayName == null || googleDisplayName.isEmpty
            ? googleProfile?.email ?? ''
            : googleDisplayName;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 980;

            final form = SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.fade(AppTheme.teal, 0.08),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: AppTheme.fade(AppTheme.teal, 0.18)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_add_alt_1_outlined,
                              size: 16, color: AppTheme.teal),
                          const SizedBox(width: 6),
                          Text(
                            'New Patient',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.teal,
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Create your account',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Fill in your information to register as a patient.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppTheme.muted,
                          ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed:
                          widget.authStore.isBusy ? null : _connectGoogle,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.text,
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                            color: AppTheme.border, width: 1.4),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                colors: [
                                  Color(0xFF4285F4),
                                  Color(0xFF34A853),
                                  Color(0xFFFBBC05),
                                  Color(0xFFEA4335),
                                  Color(0xFF4285F4),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.authStore.isGoogleRegistrationInProgress
                                ? 'Connecting to Google...'
                                : googleProfile == null
                                    ? 'Continue with Google'
                                    : 'Google account connected',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: AppTheme.text,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (googleProfile != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.fade(AppTheme.teal, 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppTheme.fade(AppTheme.teal, 0.18)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.verified_outlined,
                                color: AppTheme.teal, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    googleAccountLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppTheme.text,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Your Google email will be used for this account. Password fields are no longer required.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppTheme.textSecondary,
                                          height: 1.5,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _disconnectGoogle,
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppTheme.border)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'OR REGISTER MANUALLY',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.muted,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.9,
                                    ),
                          ),
                        ),
                        const Expanded(child: Divider(color: AppTheme.border)),
                      ],
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: Color(0xFFC53030), size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                error,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: const Color(0xFFC53030),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _sectionTitle(context, 'Personal Details'),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _fieldCard(
                          context,
                          label: 'First name',
                          width: isWide ? 236 : double.infinity,
                          child: TextFormField(
                            controller: _firstNameController,
                            decoration: const InputDecoration(
                              hintText: 'Juan',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) =>
                                (value == null || value.isEmpty)
                                    ? 'First name is required.'
                                    : null,
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Last name',
                          width: isWide ? 236 : double.infinity,
                          child: TextFormField(
                            controller: _lastNameController,
                            decoration: const InputDecoration(
                              hintText: 'Dela Cruz',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) =>
                                (value == null || value.isEmpty)
                                    ? 'Last name is required.'
                                    : null,
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Gender',
                          width: isWide ? 236 : double.infinity,
                          child: DropdownButtonFormField<String>(
                            initialValue: _gender,
                            items: const [
                              DropdownMenuItem(
                                  value: 'male', child: Text('Male')),
                              DropdownMenuItem(
                                  value: 'female', child: Text('Female')),
                              DropdownMenuItem(
                                  value: 'other', child: Text('Other')),
                            ],
                            onChanged: (value) =>
                                setState(() => _gender = value ?? 'male'),
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.wc_outlined),
                            ),
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Date of birth',
                          width: isWide ? 236 : double.infinity,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _pickBirthDate,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              child: Text(
                                _birthDate == null
                                    ? 'Select date'
                                    : _birthDate
                                            ?.toIso8601String()
                                            .split('T')
                                            .first ??
                                        'Select date',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: _birthDate == null
                                          ? AppTheme.muted
                                          : AppTheme.text,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Phone number',
                          width: isWide ? 236 : double.infinity,
                          child: TextFormField(
                            controller: _phoneController,
                            decoration: const InputDecoration(
                              hintText: '+63 912 345 6789',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: (value) =>
                                (value == null || value.isEmpty)
                                    ? 'Phone is required.'
                                    : null,
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Preferred clinic',
                          width: isWide ? 236 : double.infinity,
                          child: _loadingClinics
                              ? const LinearProgressIndicator()
                              : DropdownButtonFormField<Clinic>(
                                  initialValue: _selectedClinic,
                                  items: _clinics
                                      .map((clinic) => DropdownMenuItem<Clinic>(
                                            value: clinic,
                                            child: Text(clinic.name),
                                          ))
                                      .toList(),
                                  onChanged: (value) =>
                                      setState(() => _selectedClinic = value),
                                  decoration: const InputDecoration(
                                    prefixIcon:
                                        Icon(Icons.local_hospital_outlined),
                                  ),
                                ),
                        ),
                        _fieldCard(
                          context,
                          label: 'City',
                          width: isWide ? 236 : double.infinity,
                          child: TextFormField(
                            controller: _cityController,
                            decoration: const InputDecoration(
                              hintText: 'Baguio City',
                              prefixIcon: Icon(Icons.location_city_outlined),
                            ),
                          ),
                        ),
                        _fieldCard(
                          context,
                          label: 'Address',
                          width: isWide ? 486 : double.infinity,
                          child: TextFormField(
                            controller: _addressController,
                            decoration: const InputDecoration(
                              hintText: 'Street, Barangay, City',
                              prefixIcon: Icon(Icons.place_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _sectionTitle(context, 'Portal Access'),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _fieldCard(
                          context,
                          label: 'Email address',
                          width: isWide ? 486 : double.infinity,
                          child: TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            readOnly: googleProfile != null,
                            decoration: const InputDecoration(
                              hintText: 'your@email.com',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (value) =>
                                (value == null || value.isEmpty)
                                    ? 'Email is required.'
                                    : null,
                          ),
                        ),
                        if (googleProfile == null) ...[
                          _fieldCard(
                            context,
                            label: 'Password',
                            width: isWide ? 236 : double.infinity,
                            child: TextFormField(
                              controller: _passwordController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                hintText: 'Min. 8 characters',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              validator: (value) =>
                                  (value == null || value.length < 8)
                                      ? 'Use at least 8 characters.'
                                      : null,
                            ),
                          ),
                          _fieldCard(
                            context,
                            label: 'Confirm password',
                            width: isWide ? 236 : double.infinity,
                            child: TextFormField(
                              controller: _passwordConfirmationController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                hintText: 'Re-enter password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              validator: (value) =>
                                  value != _passwordController.text
                                      ? 'Passwords do not match.'
                                      : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _acceptedPrivacy,
                            activeColor: AppTheme.teal,
                            onChanged: (value) => setState(
                                () => _acceptedPrivacy = value ?? false),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                'I agree that the clinic may use my personal and health information to manage my patient portal account, appointments, records, and billing.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppTheme.textSecondary,
                                      height: 1.7,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: widget.authStore.isBusy ? null : _submit,
                      child: widget.authStore.isRegistering
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Create My Account'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) =>
                                LoginScreen(authStore: widget.authStore),
                          ),
                        );
                      },
                      child:
                          const Text('Already have an account? Sign in here'),
                    ),
                  ],
                ),
              ),
            );

            if (!isWide) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: form,
                ),
              );
            }

            return Row(
              children: [
                Expanded(
                  flex: 42,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(48, 52, 48, 32),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.navy, Color(0xFF0A2D42)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppTheme.teal, AppTheme.tealDark],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                  Icons.health_and_safety_outlined,
                                  color: Colors.white,
                                  size: 22),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CS Dental',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        color: Colors.white,
                                      ),
                                ),
                                Text(
                                  'Patient Portal',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color:
                                            AppTheme.fade(Colors.white, 0.38),
                                        letterSpacing: 1.1,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          'Join your clinic\'s\npatient portal',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                height: 1.15,
                              ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Create your free patient account and take control of your dental health journey.',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppTheme.fade(Colors.white, 0.52),
                                    height: 1.75,
                                  ),
                        ),
                        const SizedBox(height: 30),
                        _promoRow(context, Icons.calendar_month_outlined,
                            'Book appointments 24/7'),
                        const SizedBox(height: 12),
                        _promoRow(context, Icons.history_outlined,
                            'Track treatment history'),
                        const SizedBox(height: 12),
                        _promoRow(context, Icons.shield_outlined,
                            'Secure, private health records'),
                        const Spacer(),
                        Text(
                          'CS Dental Clinic Management System',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.fade(Colors.white, 0.28),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 58,
                  child: Container(
                    color: AppTheme.bg,
                    padding: const EdgeInsets.all(28),
                    child: Container(
                      padding: const EdgeInsets.all(34),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: form,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _promoRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.fade(AppTheme.teal, 0.16),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AppTheme.fade(AppTheme.teal, 0.3)),
          ),
          child: Icon(icon, color: const Color(0xFF5EEAD4), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.fade(Colors.white, 0.72),
                ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String label) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.border)),
      ],
    );
  }

  Widget _fieldCard(
    BuildContext context, {
    required String label,
    required double width,
    required Widget child,
  }) {
    return SizedBox(
      width: width.isFinite ? width : MediaQuery.of(context).size.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
