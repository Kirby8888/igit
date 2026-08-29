import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'services/doctor_auth_store.dart';
import 'ui/screens/doctor_auth_gate.dart';

class DentalDoctorApp extends StatefulWidget {
  const DentalDoctorApp({super.key});

  @override
  State<DentalDoctorApp> createState() => _DentalDoctorAppState();
}

class _DentalDoctorAppState extends State<DentalDoctorApp> {
  final DoctorAuthStore _authStore = DoctorAuthStore();

  @override
  void initState() {
    super.initState();
    _authStore.bootstrap();
  }

  @override
  void dispose() {
    _authStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CS Dental Doctor Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: DoctorAuthGate(authStore: _authStore),
    );
  }
}
