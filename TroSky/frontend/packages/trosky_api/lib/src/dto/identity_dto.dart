// Ghana Card verification and trusted (emergency) contacts.
//
// Plain Dart classes (not freezed), like favourite_place_dto.dart.
// Trusted contacts match backend/app/schemas/user.py
// (EmergencyContact*). The Ghana Card shapes are the ones requested in
// docs/backend-requests.md (R-GHANA-CARD): the backend doesn't have
// `/users/me/ghana-card` yet.

/// Where a passenger's optional Ghana Card check stands.
enum GhanaCardStatus {
  /// Never sent (or the backend doesn't offer verification yet).
  unverified('unverified'),

  /// Sent, waiting for an admin.
  pending('pending'),

  /// Approved: the profile shows the verified badge.
  verified('verified'),

  /// The last one was turned down; it can be sent again.
  rejected('rejected');

  const GhanaCardStatus(this.wire);
  final String wire;

  static GhanaCardStatus fromWire(String? value) {
    for (final status in values) {
      if (status.wire == value) return status;
    }
    return GhanaCardStatus.unverified;
  }
}

/// `GET /users/me/ghana-card` (requested). [cardNumber] comes masked,
/// with the middle digits hidden.
class GhanaCardStatusResponse {
  const GhanaCardStatusResponse({
    required this.status,
    this.cardNumber,
    this.rejectionReason,
    this.submittedAt,
    this.verifiedAt,
  });

  const GhanaCardStatusResponse.unverified()
    : this(status: GhanaCardStatus.unverified);

  final GhanaCardStatus status;
  final String? cardNumber;
  final String? rejectionReason;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;

  factory GhanaCardStatusResponse.fromJson(Map<String, dynamic> json) =>
      GhanaCardStatusResponse(
        status: GhanaCardStatus.fromWire(json['status'] as String?),
        cardNumber: json['card_number'] as String?,
        rejectionReason: json['rejection_reason'] as String?,
        submittedAt: _date(json['submitted_at']),
        verifiedAt: _date(json['verified_at']),
      );
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// One photo for `POST /users/me/ghana-card`.
class UploadPhoto {
  const UploadPhoto({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final List<int> bytes;
  final String filename;

  /// `image/jpeg` or `image/png`.
  final String contentType;
}

/// `EmergencyContactResponse`: someone SOS alerts are texted to.
class EmergencyContactResponse {
  const EmergencyContactResponse({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.isPrimary,
    required this.createdAt,
    this.relationshipLabel,
  });

  final String id;
  final String name;
  final String phoneNumber;
  final String? relationshipLabel;
  final bool isPrimary;
  final DateTime createdAt;

  factory EmergencyContactResponse.fromJson(Map<String, dynamic> json) =>
      EmergencyContactResponse(
        id: json['id'] as String,
        name: json['name'] as String,
        phoneNumber: json['phone_number'] as String,
        relationshipLabel: json['relationship_label'] as String?,
        isPrimary: json['is_primary'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

/// `EmergencyContactCreateRequest`.
class EmergencyContactCreateRequest {
  const EmergencyContactCreateRequest({
    required this.name,
    required this.phoneNumber,
    this.relationshipLabel,
    this.isPrimary = false,
  });

  final String name;
  final String phoneNumber;
  final String? relationshipLabel;
  final bool isPrimary;

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone_number': phoneNumber,
    if (relationshipLabel != null) 'relationship_label': relationshipLabel,
    'is_primary': isPrimary,
  };
}
