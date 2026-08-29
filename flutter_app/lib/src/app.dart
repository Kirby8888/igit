import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'services/auth_store.dart';
import 'ui/screens/auth_gate.dart';

class DentalFlutterApp extends StatefulWidget {
  const DentalFlutterApp({super.key});

  @override
  State<DentalFlutterApp> createState() => _DentalFlutterAppState();
}

class _DentalFlutterAppState extends State<DentalFlutterApp> {
  final AuthStore _authStore = AuthStore();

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
      title: 'CS Dental Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: AuthGate(authStore: _authStore),
    );
  }
}
