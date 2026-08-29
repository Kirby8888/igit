import 'package:flutter/material.dart';

import '../../services/doctor_auth_store.dart';
import 'doctor_appointments_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'doctor_profile_screen.dart';

class DoctorHomeShell extends StatefulWidget {
  const DoctorHomeShell({super.key, required this.authStore});

  final DoctorAuthStore authStore;

  @override
  State<DoctorHomeShell> createState() => _DoctorHomeShellState();
}

class _DoctorHomeShellState extends State<DoctorHomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      DoctorDashboardScreen(authStore: widget.authStore),
      DoctorAppointmentsScreen(authStore: widget.authStore),
      DoctorProfileScreen(authStore: widget.authStore),
    ];

    return Scaffold(
      body: KeyedSubtree(
        key: ValueKey<int>(_currentIndex),
        child: screens[_currentIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), label: 'Appointments'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
