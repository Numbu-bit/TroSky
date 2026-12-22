/// `CallStatus` (backend/app/models/calls.py). [ringing] and [answered] are
/// under way; the others say how a call ended.
enum CallStatus {
  ringing,
  answered,
  ended,
  declined,
  missed,
  cancelled;

  bool get live => this == ringing || this == answered;

  /// One this app doesn't know is over, so no call can get stuck on it.
  static CallStatus parse(Object? value) =>
      values.firstWhere((status) => status.name == value, orElse: () => ended);
}

/// `CallResponse`: a call between a passenger and the driver of their trip,
/// as this person sees it. It never holds a phone number.
class CallResponse {
  const CallResponse({
    required this.id,
    required this.bookingId,
    required this.status,
    required this.incoming,
    required this.withDriver,
    required this.createdAt,
    required this.expiresAt,
    this.otherPartyName,
    this.answeredAt,
  });

  final String id;
  final String bookingId;
  final CallStatus status;

  /// They are calling this person.
  final bool incoming;

  /// The other person is the driver; if not, a passenger.
  final bool withDriver;

  /// Their first name.
  final String? otherPartyName;
  final DateTime createdAt;

  /// When it stops ringing; once answered, when the backend ends it. Compare
  /// it with [createdAt] or [answeredAt], not with the phone's clock.
  final DateTime expiresAt;
  final DateTime? answeredAt;

  factory CallResponse.fromJson(Map<String, dynamic> json) => CallResponse(
    id: json['id'] as String,
    bookingId: json['booking_id'] as String,
    status: CallStatus.parse(json['status']),
    incoming: json['direction'] == 'incoming',
    withDriver: json['other_party'] == 'driver',
    otherPartyName: json['other_party_name'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    expiresAt: DateTime.parse(json['expires_at'] as String),
    answeredAt: switch (json['answered_at']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
  );
}

/// `CallJoinResponse`: the call and the way into its sound.
class CallJoinResponse {
  const CallJoinResponse({
    required this.call,
    required this.url,
    required this.token,
  });

  final CallResponse call;

  /// The call service's address.
  final String url;

  /// Lets this person into this call only. Never log it.
  final String token;

  factory CallJoinResponse.fromJson(Map<String, dynamic> json) =>
      CallJoinResponse(
        call: CallResponse.fromJson(json),
        url: json['join_url'] as String,
        token: json['join_token'] as String,
      );

  @override
  String toString() => 'CallJoinResponse(${call.id}, token: [redacted])';
}

/// `CurrentCallResponse`: the call this person is in or being rung for, and
/// whether anyone may ring them now.
class CurrentCallResponse {
  const CurrentCallResponse({required this.call, required this.canBeCalled});

  final CallResponse? call;

  /// They have a paid booking, or passengers, on a trip that is on or about
  /// to start. The app listens for calls only while this is true.
  final bool canBeCalled;

  factory CurrentCallResponse.fromJson(Map<String, dynamic> json) =>
      CurrentCallResponse(
        call: switch (json['call']) {
          final Map<Object?, Object?> call => CallResponse.fromJson(
            call.cast<String, dynamic>(),
          ),
          _ => null,
        },
        canBeCalled: json['can_be_called'] as bool? ?? false,
      );
}
