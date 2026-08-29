import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/doctor_profile.dart';
import 'doctor_api_service.dart';

class DoctorAuthStore extends ChangeNotifier {
  DoctorAuthStore({DoctorApiService? apiService})
      : _apiService = apiService ?? DoctorApiService();

  static const _tokenKey = 'doctor_token';

  final DoctorApiService _apiService;

  String? _token;
  DoctorProfile? _doctor;
  bool _isReady = false;
  bool _isBusy = false;

  bool get isReady => _isReady;
  bool get isBusy => _isBusy;
  bool get isLoggedIn => _token != null && _doctor != null;
  DoctorProfile? get doctor => _doctor;
  String? get token => _token;
  DoctorApiService get api => _apiService;

  Future<void> bootstrap() async {
    _setBusy(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);

      final savedToken = _token;
      if (savedToken != null) {
        try {
          _doctor = await _apiService.fetchMe(savedToken);
        } catch (_) {
          await prefs.remove(_tokenKey);
          _token = null;
          _doctor = null;
        }
      }

      _isReady = true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final result = await _apiService.login(email: email, password: password);
      _token = result.token;
      _doctor = result.doctor;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> refreshDoctor() async {
    final token = _token;
    if (token == null) return;
    _doctor = await _apiService.fetchMe(token);
    notifyListeners();
  }

  Future<void> logout() async {
    final token = _token;
    if (token != null) {
      try {
        await _apiService.logout(token);
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _token = null;
    _doctor = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}
