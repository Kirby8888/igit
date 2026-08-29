import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _error = null);

    try {
      await widget.authStore.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to sign in right now. Please try again.');
    }
  }

  Future<void> _submitGoogle() async {
    setState(() => _error = null);

    try {
      await widget.authStore.loginWithGoogle();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error =
          'Google sign-in could not be completed right now. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final isCompactPhone = !isWide &&
                (constraints.maxWidth < 380 || constraints.maxHeight < 760);
            final isVeryShortPhone = !isWide && constraints.maxHeight < 700;
            final outerPadding = isCompactPhone
                ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
                : const EdgeInsets.all(28);
            final cardPadding = isCompactPhone ? 20.0 : 34.0;
            final titleStyle = isCompactPhone
                ? Theme.of(context).textTheme.titleLarge
                : Theme.of(context).textTheme.headlineSmall;
            final descriptionStyle = isCompactPhone
                ? Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppTheme.muted)
                : Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: AppTheme.muted);

            final form = Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                            const Icon(Icons.person_outline,
                                size: 16, color: AppTheme.teal),
                            const SizedBox(width: 6),
                            Text(
                              'Patient Portal',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppTheme.teal,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Sign in to your account',
                        style: titleStyle,
                      ),
                      SizedBox(height: isCompactPhone ? 4 : 6),
                      Text(
                        'Enter your registered email and password to access your portal.',
                        style: descriptionStyle,
                      ),
                      SizedBox(height: isCompactPhone ? 14 : 18),
                      OutlinedButton(
                        onPressed:
                            widget.authStore.isBusy ? null : _submitGoogle,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.text,
                          backgroundColor: Colors.white,
                          side: const BorderSide(
                              color: AppTheme.border, width: 1.4),
                          minimumSize:
                              Size.fromHeight(isCompactPhone ? 48 : 52),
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
                              widget.authStore.isGoogleLoginInProgress
                                  ? 'Connecting to Google...'
                                  : 'Continue with Google',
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
                      SizedBox(height: isCompactPhone ? 12 : 16),
                      Row(
                        children: [
                          const Expanded(
                              child: Divider(color: AppTheme.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'OR SIGN IN WITH EMAIL',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppTheme.muted,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                  ),
                            ),
                          ),
                          const Expanded(
                              child: Divider(color: AppTheme.border)),
                        ],
                      ),
                      if (!isWide && !isVeryShortPhone) ...[
                        SizedBox(height: isCompactPhone ? 14 : 18),
                        Container(
                          padding: EdgeInsets.all(isCompactPhone ? 14 : 18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.navy, AppTheme.navy2],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your smile, your health hub',
                                style: (isCompactPhone
                                        ? Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                        : Theme.of(context)
                                            .textTheme
                                            .titleLarge)
                                    ?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: isCompactPhone ? 6 : 8),
                              Text(
                                'Book appointments, review records, and manage your patient profile from the app.',
                                style: (isCompactPhone
                                        ? Theme.of(context).textTheme.bodySmall
                                        : Theme.of(context)
                                            .textTheme
                                            .bodyMedium)
                                    ?.copyWith(
                                  color: AppTheme.fade(Colors.white, 0.68),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                      SizedBox(height: isCompactPhone ? 18 : 24),
                      Text(
                        'Email address',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      SizedBox(height: isCompactPhone ? 4 : 6),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'your@email.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) => (value == null || value.isEmpty)
                            ? 'Email is required.'
                            : null,
                      ),
                      SizedBox(height: isCompactPhone ? 12 : 14),
                      Text(
                        'Password',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      SizedBox(height: isCompactPhone ? 4 : 6),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          hintText: '********',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) => (value == null || value.isEmpty)
                            ? 'Password is required.'
                            : null,
                      ),
                      SizedBox(height: isCompactPhone ? 18 : 22),
                      FilledButton(
                        onPressed: widget.authStore.isBusy ? null : _submit,
                        child: widget.authStore.isLoggingIn
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text('Enter Portal'),
                      ),
                      SizedBox(height: isCompactPhone ? 10 : 14),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RegisterScreen(authStore: widget.authStore),
                            ),
                          );
                        },
                        child: const Text('No account yet? Register here'),
                      ),
                    ],
                  ),
                ),
              ),
            );

            if (!isWide) {
              return SingleChildScrollView(
                padding: outerPadding,
                child: Container(
                  padding: EdgeInsets.all(cardPadding),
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
                  flex: 45,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(48, 52, 48, 40),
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
                          'Your smile,\nyour health hub',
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
                          'Access your dental records, book appointments, and track your treatment history all in one place.',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppTheme.fade(Colors.white, 0.58),
                                    height: 1.7,
                                  ),
                        ),
                        const SizedBox(height: 32),
                        _promoRow(context, Icons.calendar_month_outlined,
                            'Book and manage appointments online'),
                        const SizedBox(height: 12),
                        _promoRow(context, Icons.folder_open_outlined,
                            'View your complete dental records'),
                        const SizedBox(height: 12),
                        _promoRow(context, Icons.receipt_long_outlined,
                            'Check invoices and payment history'),
                        const SizedBox(height: 30),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.fade(AppTheme.gold, 0.15),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: AppTheme.fade(AppTheme.gold, 0.28)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shield_outlined,
                                  color: AppTheme.gold, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                'Your data is secure and private',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppTheme.gold,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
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
                  flex: 55,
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
}
