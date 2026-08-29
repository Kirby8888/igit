import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';

import '../models/notification.dart';
import '../models/appointment.dart';
import 'api_client.dart';
import 'local_cache_service.dart';

class NotificationService {
  NotificationService({
    ApiClient? client,
    LocalCacheService? cache,
  }) : _client = client ?? ApiClient(),
       _cache = cache ?? LocalCacheService.instance;

  final ApiClient _client;
  final LocalCacheService _cache;
  
  static const _notificationsCacheKey = 'patient_notifications';
  static const _settingsCacheKey = 'notification_settings';
  
  final _notificationController = StreamController<List<PatientNotification>>.broadcast();
  final _unreadCountController = StreamController<int>.broadcast();
  
  List<PatientNotification> _notifications = [];
  NotificationSettings _settings = const NotificationSettings();

  Stream<List<PatientNotification>> get notifications => _notificationController.stream;
  Stream<int> get unreadCount => _unreadCountController.stream;
  
  List<PatientNotification> get currentNotifications => UnmodifiableListView(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;

  Future<void> initialize() async {
    await _loadSettings();
    await _loadNotifications();
  }

  Future<void> _loadSettings() async {
    try {
      final cached = await _cache.readJsonMap(_settingsCacheKey);
      if (cached != null) {
        _settings = NotificationSettings.fromJson(cached);
      }
    } catch (e) {
      debugPrint('Error loading notification settings: $e');
    }
  }

  Future<void> _loadNotifications() async {
    try {
      final cached = await _cache.readJsonList(_notificationsCacheKey);
      if (cached != null) {
        _notifications = cached
            .map((item) => PatientNotification.fromJson(item as Map<String, dynamic>))
            .toList();
        _notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading cached notifications: $e');
    }
  }

  Future<void> fetchNotifications(String token) async {
    try {
      final json = await _client.get('/patient/notifications', token: token);
      final items = json['notifications'] as List<dynamic>? ?? const [];
      
      _notifications = items
          .map((item) => PatientNotification.fromJson(item as Map<String, dynamic>))
          .toList();
      
      await _cache.saveJson(_notificationsCacheKey, items);
      _notifyListeners();
    } on ApiException catch (error) {
      debugPrint('API error fetching notifications: ${error.message}');
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
    }
  }

  Future<void> markAsRead(String token, int notificationId) async {
    try {
      await _client.post('/patient/notifications/$notificationId/read', token: token);
      
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        await _cache.saveJson(_notificationsCacheKey, _notifications.map((n) => n.toJson()).toList());
        _notifyListeners();
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead(String token) async {
    try {
      await _client.post('/patient/notifications/read-all', token: token);
      
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      await _cache.saveJson(_notificationsCacheKey, _notifications.map((n) => n.toJson()).toList());
      _notifyListeners();
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }

  Future<void> deleteNotification(String token, int notificationId) async {
    try {
      await _client.delete('/patient/notifications/$notificationId', token: token);
      
      _notifications.removeWhere((n) => n.id == notificationId);
      await _cache.saveJson(_notificationsCacheKey, _notifications.map((n) => n.toJson()).toList());
      _notifyListeners();
    } catch (e) {
      debugPrint('Error deleting notification: $e');
    }
  }

  void createLocalNotification({
    required NotificationType type,
    required String title,
    required String message,
    int? appointmentId,
    String? actionUrl,
    NotificationPriority priority = NotificationPriority.normal,
  }) {
    if (!_shouldCreateNotification(type)) return;

    final notification = PatientNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      type: type,
      title: title,
      message: message,
      createdAt: DateTime.now(),
      appointmentId: appointmentId,
      actionUrl: actionUrl,
      priority: priority,
    );

    _notifications.insert(0, notification);
    _cache.saveJson(_notificationsCacheKey, _notifications.map((n) => n.toJson()).toList());
    _notifyListeners();
  }

  bool _shouldCreateNotification(NotificationType type) {
    switch (type) {
      case NotificationType.appointmentBooked:
        return _settings.appointmentConfirmations;
      case NotificationType.appointmentReminder:
        return _settings.appointmentReminders;
      case NotificationType.appointmentCancelled:
        return _settings.appointmentCancellations;
      case NotificationType.appointmentRescheduled:
        return _settings.appointmentRescheduling;
      case NotificationType.appointmentConfirmed:
        return _settings.appointmentConfirmations;
      case NotificationType.general:
        return _settings.generalNotifications;
    }
  }

  void createAppointmentNotification(Appointment appointment, NotificationType type) {
    String title;
    String message;

    switch (type) {
      case NotificationType.appointmentBooked:
        title = 'Appointment Booked Successfully';
        message = 'Your appointment ${appointment.appointmentNo} has been booked for ${appointment.appointmentDate} at ${appointment.formattedTime}.';
        break;
      case NotificationType.appointmentReminder:
        title = 'Appointment Reminder';
        message = 'Reminder: You have an appointment ${appointment.appointmentNo} on ${appointment.appointmentDate} at ${appointment.formattedTime}.';
        break;
      case NotificationType.appointmentCancelled:
        title = 'Appointment Cancelled';
        message = 'Your appointment ${appointment.appointmentNo} has been cancelled.';
        break;
      case NotificationType.appointmentRescheduled:
        title = 'Appointment Rescheduled';
        message = 'Your appointment has been rescheduled to ${appointment.appointmentDate} at ${appointment.formattedTime}.';
        break;
      case NotificationType.appointmentConfirmed:
        title = 'Appointment Confirmed';
        message = 'Your appointment ${appointment.appointmentNo} has been confirmed for ${appointment.appointmentDate} at ${appointment.formattedTime}.';
        break;
      default:
        return;
    }

    createLocalNotification(
      type: type,
      title: title,
      message: message,
      appointmentId: appointment.id,
      priority: _getPriorityForType(type),
    );
  }

  NotificationPriority _getPriorityForType(NotificationType type) {
    switch (type) {
      case NotificationType.appointmentReminder:
      case NotificationType.appointmentBooked:
        return NotificationPriority.high;
      case NotificationType.appointmentCancelled:
      case NotificationType.appointmentRescheduled:
        return NotificationPriority.high;
      case NotificationType.appointmentConfirmed:
        return NotificationPriority.normal;
      default:
        return NotificationPriority.normal;
    }
  }

  Future<void> updateSettings(NotificationSettings newSettings) async {
    _settings = newSettings;
    await _cache.saveJson(_settingsCacheKey, newSettings.toJson());
  }

  NotificationSettings get settings => _settings;

  void _notifyListeners() {
    _notificationController.add(_notifications);
    _unreadCountController.add(unreadNotificationCount);
  }

  void dispose() {
    _notificationController.close();
    _unreadCountController.close();
  }

  Future<List<PatientNotification>> getUnreadNotifications() async {
    return _notifications.where((n) => !n.isRead).toList();
  }

  Future<void> clearAllNotifications() async {
    _notifications.clear();
    await _cache.saveJson(_notificationsCacheKey, []);
    _notifyListeners();
  }

  void checkForUpcomingAppointments(List<Appointment> appointments) {
    if (!_settings.appointmentReminders) return;

    final now = DateTime.now();
    final reminderThreshold = Duration(hours: _settings.reminderHoursBefore);

    for (final appointment in appointments) {
      try {
        final appointmentDateTime = DateTime.parse('${appointment.appointmentDate} ${appointment.appointmentTime}');
        final timeUntilAppointment = appointmentDateTime.difference(now);

        if (timeUntilAppointment > Duration.zero && 
            timeUntilAppointment <= reminderThreshold &&
            timeUntilAppointment > Duration(hours: 1)) {
          
          final hasExistingReminder = _notifications.any((n) =>
              n.appointmentId == appointment.id &&
              n.type == NotificationType.appointmentReminder &&
              !n.isRead);

          if (!hasExistingReminder) {
            createAppointmentNotification(appointment, NotificationType.appointmentReminder);
          }
        }
      } catch (e) {
        debugPrint('Error parsing appointment date for ${appointment.appointmentNo}: $e');
      }
    }
  }
}
