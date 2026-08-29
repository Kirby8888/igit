enum NotificationType {
  appointmentBooked,
  appointmentReminder,
  appointmentCancelled,
  appointmentRescheduled,
  appointmentConfirmed,
  general,
}

class PatientNotification {
  const PatientNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.appointmentId,
    this.actionUrl,
    this.priority = NotificationPriority.normal,
  });

  final int id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final int? appointmentId;
  final String? actionUrl;
  final NotificationPriority priority;

  factory PatientNotification.fromJson(Map<String, dynamic> json) {
    return PatientNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: _parseNotificationType(json['type']?.toString()),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
      appointmentId: (json['appointment_id'] as num?)?.toInt(),
      actionUrl: json['action_url']?.toString(),
      priority: _parsePriority(json['priority']?.toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'message': message,
      'created_at': createdAt.toIso8601String(),
      'is_read': isRead,
      'appointment_id': appointmentId,
      'action_url': actionUrl,
      'priority': priority.name,
    };
  }

  PatientNotification copyWith({
    int? id,
    NotificationType? type,
    String? title,
    String? message,
    DateTime? createdAt,
    bool? isRead,
    int? appointmentId,
    String? actionUrl,
    NotificationPriority? priority,
  }) {
    return PatientNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      appointmentId: appointmentId ?? this.appointmentId,
      actionUrl: actionUrl ?? this.actionUrl,
      priority: priority ?? this.priority,
    );
  }

  static NotificationType _parseNotificationType(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'appointment_booked':
        return NotificationType.appointmentBooked;
      case 'appointment_reminder':
        return NotificationType.appointmentReminder;
      case 'appointment_cancelled':
        return NotificationType.appointmentCancelled;
      case 'appointment_rescheduled':
        return NotificationType.appointmentRescheduled;
      case 'appointment_confirmed':
        return NotificationType.appointmentConfirmed;
      default:
        return NotificationType.general;
    }
  }

  static NotificationPriority _parsePriority(String? priorityString) {
    switch (priorityString?.toLowerCase()) {
      case 'high':
        return NotificationPriority.high;
      case 'low':
        return NotificationPriority.low;
      default:
        return NotificationPriority.normal;
    }
  }
}

enum NotificationPriority {
  low,
  normal,
  high,
}

class NotificationSettings {
  const NotificationSettings({
    this.appointmentReminders = true,
    this.appointmentConfirmations = true,
    this.appointmentCancellations = true,
    this.appointmentRescheduling = true,
    this.generalNotifications = true,
    this.reminderHoursBefore = 24,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
  });

  final bool appointmentReminders;
  final bool appointmentConfirmations;
  final bool appointmentCancellations;
  final bool appointmentRescheduling;
  final bool generalNotifications;
  final int reminderHoursBefore;
  final bool soundEnabled;
  final bool vibrationEnabled;

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      appointmentReminders: json['appointment_reminders'] as bool? ?? true,
      appointmentConfirmations: json['appointment_confirmations'] as bool? ?? true,
      appointmentCancellations: json['appointment_cancellations'] as bool? ?? true,
      appointmentRescheduling: json['appointment_rescheduling'] as bool? ?? true,
      generalNotifications: json['general_notifications'] as bool? ?? true,
      reminderHoursBefore: (json['reminder_hours_before'] as num?)?.toInt() ?? 24,
      soundEnabled: json['sound_enabled'] as bool? ?? true,
      vibrationEnabled: json['vibration_enabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'appointment_reminders': appointmentReminders,
      'appointment_confirmations': appointmentConfirmations,
      'appointment_cancellations': appointmentCancellations,
      'appointment_rescheduling': appointmentRescheduling,
      'general_notifications': generalNotifications,
      'reminder_hours_before': reminderHoursBefore,
      'sound_enabled': soundEnabled,
      'vibration_enabled': vibrationEnabled,
    };
  }

  NotificationSettings copyWith({
    bool? appointmentReminders,
    bool? appointmentConfirmations,
    bool? appointmentCancellations,
    bool? appointmentRescheduling,
    bool? generalNotifications,
    int? reminderHoursBefore,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    return NotificationSettings(
      appointmentReminders: appointmentReminders ?? this.appointmentReminders,
      appointmentConfirmations: appointmentConfirmations ?? this.appointmentConfirmations,
      appointmentCancellations: appointmentCancellations ?? this.appointmentCancellations,
      appointmentRescheduling: appointmentRescheduling ?? this.appointmentRescheduling,
      generalNotifications: generalNotifications ?? this.generalNotifications,
      reminderHoursBefore: reminderHoursBefore ?? this.reminderHoursBefore,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }
}
