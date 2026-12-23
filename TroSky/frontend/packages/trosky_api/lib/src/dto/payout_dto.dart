import 'json_decimal.dart';

/// `PayoutNumberCodeResponse` from `POST /wallet/payout-number/send-code`.
class PayoutNumberCodeResponse {
  const PayoutNumberCodeResponse({
    required this.maskedNumber,
    required this.expiresInSeconds,
  });

  final String maskedNumber;
  final int expiresInSeconds;

  factory PayoutNumberCodeResponse.fromJson(Map<String, dynamic> json) =>
      PayoutNumberCodeResponse(
        maskedNumber: json['masked_number'] as String,
        expiresInSeconds: json['expires_in_seconds'] as int,
      );
}

/// `HeldEarningResponse` from `GET /wallet/held-earnings`: a driver's pay
/// for passengers whose ticket wasn't scanned, kept until the TroSky team
/// has looked at the trip.
class HeldEarningResponse {
  const HeldEarningResponse({
    required this.id,
    required this.tripId,
    required this.amount,
    required this.passengersNotScanned,
    this.cashWithOtherDriver = false,
    required this.createdAt,
  });

  final String id;
  final String tripId;

  /// A decimal string, as all money.
  final String amount;
  final int passengersNotScanned;

  /// Held because the driver before them took the passengers' cash.
  final bool cashWithOtherDriver;
  final DateTime createdAt;

  factory HeldEarningResponse.fromJson(Map<String, dynamic> json) =>
      HeldEarningResponse(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        amount: decimalString(json['amount']),
        passengersNotScanned: json['passengers_not_scanned'] as int,
        cashWithOtherDriver: json['cash_with_other_driver'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
