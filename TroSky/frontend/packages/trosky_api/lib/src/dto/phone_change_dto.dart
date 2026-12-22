// Changing the account's phone number (`/users/me/change-phone`). Neither
// class prints what it carries: numbers, passwords and codes stay out of
// logs.

/// How the code was sent: texted to the new number, or emailed to the
/// account's address while the server sends codes by email.
enum PhoneChangeChannel { sms, email }

class ChangePhoneRequest {
  const ChangePhoneRequest({
    required this.newPhoneNumber,
    required this.currentPassword,
  });

  /// E.164.
  final String newPhoneNumber;
  final String currentPassword;

  Map<String, dynamic> toJson() => {
    'new_phone_number': newPhoneNumber,
    'current_password': currentPassword,
  };
}

class ChangePhoneConfirmRequest {
  const ChangePhoneConfirmRequest({
    required this.newPhoneNumber,
    required this.code,
  });

  final String newPhoneNumber;
  final String code;

  Map<String, dynamic> toJson() => {
    'new_phone_number': newPhoneNumber,
    'code': code,
  };
}

class PhoneChangeStartedResponse {
  const PhoneChangeStartedResponse({
    required this.channel,
    required this.otpSentTo,
  });

  factory PhoneChangeStartedResponse.fromJson(Map<String, dynamic> json) =>
      PhoneChangeStartedResponse(
        channel: json['channel'] == 'email'
            ? PhoneChangeChannel.email
            : PhoneChangeChannel.sms,
        otpSentTo: json['otp_sent_to'] as String,
      );

  final PhoneChangeChannel channel;

  /// The new number, or the account's email address.
  final String otpSentTo;
}
