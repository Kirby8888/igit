import 'package:flutter/material.dart';

import '../../services/doctor_auth_store.dart';
import 'doctor_home_shell.dart';
import 'doctor_login_screen.dart';

class DoctorAuthGate extends StatelessWidget {
  const DoctorAuthGate({
    super.key,
    required this.authStore,
  });

  final DoctorAuthStore authStore;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: authStore,
      builder: (context, _) {
        if (!authStore.isReady) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!authStore.isLoggedIn) {
          return DoctorLoginScreen(authStore: authStore);
        }

        return DoctorHomeShell(authStore: authStore);
      },
    );
  }
}
