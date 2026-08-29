import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _webApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL_WEB',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
  static const String _androidApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL_ANDROID',
    defaultValue: 'http://192.168.100.4:8000/api',
  );
  static const String _defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.100.4:8000/api',
  );
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '',
  );
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static String get apiBaseUrl {
    if (kIsWeb) {
      return _webApiBaseUrl;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _androidApiBaseUrl;
      default:
        return _defaultApiBaseUrl;
    }
  }
}
