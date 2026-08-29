import '../models/appointment.dart';
import '../models/chat_message.dart';
import '../models/clinic.dart';
import '../models/dashboard_data.dart';
import '../models/medical_record.dart';
import '../models/patient_profile.dart';
import '../models/portal_settings.dart';
import 'api_client.dart';
import 'local_cache_service.dart';

class AuthResult {
  const AuthResult({
    required this.token,
    required this.patient,
  });

  final String token;
  final PatientProfile patient;
}

class RecordsData {
  const RecordsData({
    required this.treatments,
    required this.invoices,
  });

  final List<TreatmentRecord> treatments;
  final List<InvoiceRecord> invoices;
}

class BookingAvailability {
  const BookingAvailability({
    required this.slots,
    required this.dentists,
    this.bookingRestricted = false,
    this.restrictionMessage,
  });

  final List<Map<String, dynamic>> slots;
  final List<Map<String, dynamic>> dentists;
  final bool bookingRestricted;
  final String? restrictionMessage;
}

class LoadResult<T> {
  const LoadResult({
    required this.data,
    required this.isFromCache,
  });

  final T data;
  final bool isFromCache;
}

class PatientApiService {
  PatientApiService({
    ApiClient? client,
    LocalCacheService? cache,
  })  : _client = client ?? ApiClient(),
        _cache = cache ?? LocalCacheService.instance;

  final ApiClient _client;
  final LocalCacheService _cache;

  static const _profileCacheKey = 'patient_profile';
  static const _clinicsCacheKey = 'patient_clinics';
  static const _dashboardCacheKey = 'patient_dashboard';
  static const _appointmentsCacheKey = 'patient_appointments';
  static const _recordsCacheKey = 'patient_records';
  static const _settingsCacheKey = 'patient_settings';

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.post('/patient/login', body: {
      'email': email,
      'password': password,
      'device_name': 'flutter-mobile',
    });

    await _cache.saveJson(_profileCacheKey, json['patient']);

    return AuthResult(
      token: json['token'] as String,
      patient: PatientProfile.fromJson(json['patient'] as Map<String, dynamic>),
    );
  }

  Future<AuthResult> loginWithGoogle({
    required String accessToken,
  }) async {
    final json = await _client.post('/patient/google/login', body: {
      'access_token': accessToken,
      'device_name': 'flutter-mobile',
    });

    await _cache.saveJson(_profileCacheKey, json['patient']);

    return AuthResult(
      token: json['token'] as String,
      patient: PatientProfile.fromJson(json['patient'] as Map<String, dynamic>),
    );
  }

  Future<AuthResult> register(Map<String, dynamic> payload) async {
    final json = await _client.post('/patient/register', body: {
      ...payload,
      'device_name': 'flutter-mobile',
    });

    await _cache.saveJson(_profileCacheKey, json['patient']);

    return AuthResult(
      token: json['token'] as String,
      patient: PatientProfile.fromJson(json['patient'] as Map<String, dynamic>),
    );
  }

  Future<void> logout(String token) async {
    await _client.post('/patient/logout', token: token);
  }

  Future<LoadResult<PatientProfile>> fetchMe(String token) async {
    try {
      final json = await _client.get('/patient/me', token: token);
      final patientJson = json['patient'] as Map<String, dynamic>;
      await _cache.saveJson(_profileCacheKey, patientJson);
      return LoadResult(
        data: PatientProfile.fromJson(patientJson),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonMap(_profileCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: PatientProfile.fromJson(cached),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<LoadResult<List<Clinic>>> fetchClinics() async {
    try {
      final json = await _client.get('/patient/clinics');
      final clinics = json['clinics'] as List<dynamic>? ?? const [];
      await _cache.saveJson(_clinicsCacheKey, clinics);
      return LoadResult(
        data: clinics
            .map((item) => Clinic.fromJson(item as Map<String, dynamic>))
            .toList(),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonList(_clinicsCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: cached
              .map((item) => Clinic.fromJson(item as Map<String, dynamic>))
              .toList(),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<LoadResult<DashboardData>> fetchDashboard(String token) async {
    try {
      final json = await _client.get('/patient/dashboard', token: token);
      await _cache.saveJson(_dashboardCacheKey, json);
      return LoadResult(
        data: DashboardData.fromJson(json),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonMap(_dashboardCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: DashboardData.fromJson(cached),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<LoadResult<List<Appointment>>> fetchAppointments(String token) async {
    try {
      final json = await _client.get('/patient/appointments', token: token);
      final items = json['appointments'] as List<dynamic>? ?? const [];
      await _cache.saveJson(_appointmentsCacheKey, items);
      return LoadResult(
        data: items
            .map((item) => Appointment.fromJson(item as Map<String, dynamic>))
            .toList(),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonList(_appointmentsCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: cached
              .map((item) => Appointment.fromJson(item as Map<String, dynamic>))
              .toList(),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<BookingAvailability> fetchAvailability({
    required String token,
    required int clinicId,
    required String appointmentDate,
    int? dentistId,
  }) async {
    try {
      final json = await _client.get(
        '/patient/book/availability',
        token: token,
        query: {
          'clinic_id': '$clinicId',
          'appointment_date': appointmentDate,
          if (dentistId != null) 'dentist_id': '$dentistId',
        },
      );

      return BookingAvailability(
        slots: _jsonMapList(json['slots'] ?? []),
        dentists: _jsonMapList(json['dentists'] ?? []),
        bookingRestricted: json['booking_restricted'] as bool? ?? false,
        restrictionMessage: json['message']?.toString(),
      );
    } catch (e) {
      throw ApiException('Failed to fetch availability: ${e.toString()}');
    }
  }

  Future<Appointment> bookAppointment({
    required String token,
    required int clinicId,
    int? dentistId,
    required String date,
    required String time,
    String? notes,
  }) async {
    try {
      final json = await _client.post('/patient/book', token: token, body: {
        'clinic_id': clinicId,
        if (dentistId != null) 'dentist_id': dentistId,
        'appointment_date': date,
        'appointment_time': time,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });

      final appointmentJson = json['appointment'] as Map<String, dynamic>?;
      if (appointmentJson == null) {
        throw ApiException('Invalid appointment response from server');
      }
      
      return Appointment.fromJson(appointmentJson);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to book appointment: ${e.toString()}');
    }
  }

  Future<LoadResult<RecordsData>> fetchRecords(String token) async {
    try {
      final json = await _client.get('/patient/records', token: token);
      await _cache.saveJson(_recordsCacheKey, json);
      return LoadResult(
        data: RecordsData(
          treatments: (json['treatments'] as List<dynamic>? ?? const [])
              .map((item) =>
                  TreatmentRecord.fromJson(item as Map<String, dynamic>))
              .toList(),
          invoices: (json['invoices'] as List<dynamic>? ?? const [])
              .map((item) =>
                  InvoiceRecord.fromJson(item as Map<String, dynamic>))
              .toList(),
        ),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonMap(_recordsCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: RecordsData(
            treatments: (cached['treatments'] as List<dynamic>? ?? const [])
                .map((item) =>
                    TreatmentRecord.fromJson(item as Map<String, dynamic>))
                .toList(),
            invoices: (cached['invoices'] as List<dynamic>? ?? const [])
                .map((item) =>
                    InvoiceRecord.fromJson(item as Map<String, dynamic>))
                .toList(),
          ),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<PatientProfile> updateProfile(
      String token, Map<String, dynamic> payload) async {
    final json =
        await _client.put('/patient/profile', token: token, body: payload);
    await _cache.saveJson(_profileCacheKey, json['patient']);
    return PatientProfile.fromJson(json['patient'] as Map<String, dynamic>);
  }

  Future<LoadResult<PortalSettings>> fetchSettings(String token) async {
    try {
      final json = await _client.get('/patient/settings', token: token);
      final settingsJson = json['settings'] as Map<String, dynamic>;
      await _cache.saveJson(_settingsCacheKey, settingsJson);
      return LoadResult(
        data: PortalSettings.fromJson(settingsJson),
        isFromCache: false,
      );
    } on ApiException catch (error) {
      final cached = await _cache.readJsonMap(_settingsCacheKey);
      if (error.isNetworkError && cached != null) {
        return LoadResult(
          data: PortalSettings.fromJson(cached),
          isFromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<PortalSettings> updateSettings(
      String token, Map<String, dynamic> payload) async {
    final json =
        await _client.put('/patient/settings', token: token, body: payload);
    await _cache.saveJson(_settingsCacheKey, json['settings']);
    return PortalSettings.fromJson(json['settings'] as Map<String, dynamic>);
  }

  Future<List<ChatMessage>> sendChatMessage({
    required String token,
    required String message,
    required List<ChatMessage> history,
  }) async {
    final json = await _client.post('/patient/chatbot', token: token, body: {
      'message': message,
      'messages': history.map((item) => item.toJson()).toList(),
    });

    final messages = json['messages'] as List<dynamic>? ?? const [];
    return messages
        .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<PatientProfile?> readCachedProfile() async {
    final cached = await _cache.readJsonMap(_profileCacheKey);
    if (cached == null) {
      return null;
    }

    return PatientProfile.fromJson(cached);
  }

  Future<void> clearCachedPatientData() async {
    await _cache.clearAll();
  }

  List<Map<String, dynamic>> _jsonMapList(Object? value) {
    if (value is! List) {
      return const <Map<String, dynamic>>[];
    }

    try {
      return value
          .where((item) => item != null)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      return const <Map<String, dynamic>>[];
    }
  }
}
