class PortalSettings {
  const PortalSettings({
    required this.raw,
  });

  final Map<String, dynamic> raw;

  bool get emailAppointments =>
      (raw['notification_preferences']?['email_appointments'] as bool?) ??
      false;

  bool get emailBilling =>
      (raw['notification_preferences']?['email_billing'] as bool?) ?? false;

  bool get marketingOptIn =>
      (raw['privacy_settings']?['allow_marketing_communications'] as bool?) ??
      false;

  factory PortalSettings.fromJson(Map<String, dynamic> json) {
    return PortalSettings(raw: json);
  }
}
