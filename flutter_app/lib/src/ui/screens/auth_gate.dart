import 'package:flutter/material.dart';

import '../../services/auth_store.dart';
import 'home_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.authStore,
  });

  final AuthStore authStore;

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
          return LoginScreen(authStore: authStore);
        }

        return HomeShell(authStore: authStore);
      },
    );
  }
}
