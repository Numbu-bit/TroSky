/// `SessionResponse` (`GET /auth/sessions`): a phone or browser signed in
/// to this account.
class DeviceSessionResponse {
  const DeviceSessionResponse({
    required this.id,
    required this.createdAt,
    required this.lastSeenAt,
    required this.isCurrent,
    this.deviceName,
    this.userAgent,
  });

  final String id;
  final String? deviceName;
  final String? userAgent;
  final DateTime createdAt;
  final DateTime lastSeenAt;

  /// The session this app is using.
  final bool isCurrent;

  // `ip_address` is sent too, but the app doesn't show or keep it.
  factory DeviceSessionResponse.fromJson(Map<String, dynamic> json) =>
      DeviceSessionResponse(
        id: json['id'] as String,
        deviceName: json['device_name'] as String?,
        userAgent: json['user_agent'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        lastSeenAt: DateTime.parse(json['last_seen_at'] as String),
        isCurrent: json['is_current'] as bool? ?? false,
      );
}
