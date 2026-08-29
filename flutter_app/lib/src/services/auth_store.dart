import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../models/google_auth_profile.dart';
import '../models/patient_profile.dart';
import 'api_client.dart';
import 'patient_api_service.dart';

enum AuthBusyAction {
  bootstrap,
  login,
  register,
  googleLogin,
  googleRegistration,
}

class AuthStore extends ChangeNotifier {
  AuthStore({PatientApiService? apiService})
      : _apiService = apiService ?? PatientApiService();

  static const _tokenKey = 'patient_token';

  final PatientApiService _apiService;
  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    clientId: kIsWeb && AppConfig.googleClientId.isNotEmpty
        ? AppConfig.googleClientId
        : null,
    serverClientId: !kIsWeb && AppConfig.googleServerClientId.isNotEmpty
        ? AppConfig.googleServerClientId
        : null,
  );

  String? _token;
  PatientProfile? _patient;
  bool _isReady = false;
  bool _isBusy = false;
  bool _isUsingOfflineData = false;
  AuthBusyAction? _busyAction;

  bool get isReady => _isReady;
  bool get isBusy => _isBusy;
  bool get isLoggingIn => _busyAction == AuthBusyAction.login;
  bool get isRegistering => _busyAction == AuthBusyAction.register;
  bool get isGoogleLoginInProgress => _busyAction == AuthBusyAction.googleLogin;
  bool get isGoogleRegistrationInProgress =>
      _busyAction == AuthBusyAction.googleRegistration;
  bool get isLoggedIn => _token != null && _patient != null;
  PatientProfile? get patient => _patient;
  String? get token => _token;
  PatientApiService get api => _apiService;
  bool get isUsingOfflineData => _isUsingOfflineData;

  Future<void> bootstrap() async {
    _setBusy(true, AuthBusyAction.bootstrap);
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);

      final savedToken = _token;
      if (savedToken != null) {
        _patient = await _apiService.readCachedProfile();
        _isUsingOfflineData = _patient != null;

        try {
          final result = await _apiService.fetchMe(savedToken);
          _patient = result.data;
          _isUsingOfflineData = result.isFromCache;
        } on ApiException catch (error) {
          if (_patient != null && error.isNetworkError) {
            _isUsingOfflineData = true;
          } else {
            await prefs.remove(_tokenKey);
            _token = null;
            _patient = null;
            _isUsingOfflineData = false;
          }
        } catch (_) {
          await prefs.remove(_tokenKey);
          _token = null;
          _patient = null;
          _isUsingOfflineData = false;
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
    _setBusy(true, AuthBusyAction.login);
    try {
      final result = await _apiService.login(email: email, password: password);
      _token = result.token;
      _patient = result.patient;
      _isUsingOfflineData = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> register(Map<String, dynamic> payload) async {
    _setBusy(true, AuthBusyAction.register);
    try {
      final result = await _apiService.register(payload);
      _token = result.token;
      _patient = result.patient;
      _isUsingOfflineData = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> loginWithGoogle() async {
    _setBusy(true, AuthBusyAction.googleLogin);
    try {
      final googleProfile = await _authenticateWithGoogle();
      final result = await _apiService.loginWithGoogle(
          accessToken: googleProfile.accessToken);
      _token = result.token;
      _patient = result.patient;
      _isUsingOfflineData = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
    } finally {
      _setBusy(false);
    }
  }

  Future<GoogleAuthProfile> getGoogleRegistrationProfile() async {
    _setBusy(true, AuthBusyAction.googleRegistration);
    try {
      return await _authenticateWithGoogle();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> refreshPatient() async {
    final token = _token;
    if (token == null) return;
    final result = await _apiService.fetchMe(token);
    _patient = result.data;
    _isUsingOfflineData = result.isFromCache;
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
    await _apiService.clearCachedPatientData();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    _token = null;
    _patient = null;
    _isUsingOfflineData = false;
    notifyListeners();
  }

  void _setBusy(bool value, [AuthBusyAction? action]) {
    _isBusy = value;
    _busyAction = value ? action : null;
    notifyListeners();
  }

  Future<GoogleAuthProfile> _authenticateWithGoogle() async {
    if (kIsWeb && AppConfig.googleClientId.isEmpty) {
      throw ApiException(
        'Google sign-in for web needs a GOOGLE_CLIENT_ID build setting.',
      );
    }

    await _googleSignIn.signOut();
    final account = await _googleSignIn.signIn();
    if (account == null) {
      throw ApiException('Google sign-in was cancelled.');
    }

    final authentication = await account.authentication;
    final accessToken = authentication.accessToken;

    if (accessToken == null || accessToken.isEmpty) {
      throw ApiException(_missingGoogleAccessTokenMessage());
    }

    final splitName = _splitDisplayName(account.displayName);

    return GoogleAuthProfile(
      accessToken: accessToken,
      email: account.email,
      firstName: splitName[0],
      lastName: splitName[1],
      displayName: account.displayName,
    );
  }

  String _missingGoogleAccessTokenMessage() {
    if (kIsWeb) {
      return 'Google sign-in finished, but no access token was returned. Check that GOOGLE_CLIENT_ID matches your web OAuth client.';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Google sign-in finished, but no access token was returned. Set GOOGLE_SERVER_CLIENT_ID to your Google web client ID, use your real Android applicationId, and register that package name plus SHA-1 in Google Cloud.';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return 'Google sign-in finished, but no access token was returned. Check GOOGLE_SERVER_CLIENT_ID and your Apple platform Google Sign-In configuration.';
      default:
        return 'Google sign-in finished, but no access token was returned. Check your Google Sign-In platform configuration.';
    }
  }

  List<String> _splitDisplayName(String? displayName) {
    final normalized = (displayName ?? '').trim();
    if (normalized.isEmpty) {
      return ['', ''];
    }

    final parts = normalized.split(RegExp(r'\s+'));
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : firstName;
    return [firstName, lastName];
  }
}
