import 'package:flutter/foundation.dart';
import 'package:trosky_api/trosky_api.dart';

/// How Payment pays: from the TroSky Wallet, with a saved MTN MoMo number
/// (`payment_method_id`; a new number is saved first), or in cash to the
/// driver.
@immutable
sealed class PayMethod {
  const PayMethod();

  /// What the device keeps to offer it again: "wallet", or the number's id.
  String get key;

  /// `POST /bookings/{id}/pay`'s body.
  PayBookingRequest get request;
}

/// The TroSky Wallet: debited at once.
final class WalletPay extends PayMethod {
  const WalletPay();

  static const String walletKey = 'wallet';

  @override
  String get key => walletKey;

  @override
  PayBookingRequest get request =>
      const PayBookingRequest(channel: PaymentChannel.wallet);

  @override
  bool operator ==(Object other) => other is WalletPay;

  @override
  int get hashCode => walletKey.hashCode;
}

/// A saved MTN MoMo number: the payer approves a prompt on their phone.
final class MomoPay extends PayMethod {
  const MomoPay(this.method);

  final PaymentMethodResponse method;

  @override
  String get key => method.id;

  @override
  PayBookingRequest get request =>
      PayBookingRequest(paymentMethodId: method.id);

  @override
  bool operator ==(Object other) => other is MomoPay && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Cash, handed to the driver on the trip: booked at once, and the driver
/// (or the end of the trip) confirms it came. No discount.
final class CashPay extends PayMethod {
  const CashPay();

  static const String cashKey = 'cash';

  @override
  String get key => cashKey;

  @override
  PayBookingRequest get request =>
      const PayBookingRequest(channel: PaymentChannel.cash);

  @override
  bool operator ==(Object other) => other is CashPay;

  @override
  int get hashCode => cashKey.hashCode;
}

/// What a booking costs each way of paying.
extension BookingPrice on BookingResponse {
  /// The fare and the service fee, with nothing taken off: the cash price.
  String get fullTotal =>
      amountFrom(pesewas(fareAmount) + pesewas(platformFee));

  /// Paying in the app costs less than cash.
  bool get savesInApp => pesewas(digitalDiscount) > 0;

  /// What paying with [method] costs.
  String priceWith(PayMethod method) => switch (method) {
    CashPay() => fullTotal,
    WalletPay() ||
    MomoPay() => amountFrom(pesewas(fullTotal) - pesewas(digitalDiscount)),
  };
}

/// A masked number as Ghanaians write it, the Wallet's "055 *** 8821" (P9):
/// "+23324•••4567" gives "024 *** 4567". Other forms come back unchanged.
/// The spaces don't break, so a sentence never splits the number.
String localMasked(String masked) {
  final match = RegExp(r'^\+233(\d{2})\D+(\d{4})$').firstMatch(masked);
  if (match == null) return masked;
  return '0${match[1]}\u00A0***\u00A0${match[2]}';
}

/// [amount] ("16.50") in pesewas, so money is compared without doubles.
int pesewas(String amount) {
  final negative = amount.startsWith('-');
  final digits = negative ? amount.substring(1) : amount;
  final parts = digits.split('.');
  final fraction = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
  final value =
      int.parse(parts[0].isEmpty ? '0' : parts[0]) * 100 +
      int.parse(fraction.substring(0, 2));
  return negative ? -value : value;
}

/// 1650 pesewas as the API writes money ("16.50").
String amountFrom(int pesewas) {
  final value = pesewas.abs();
  return '${pesewas < 0 ? '-' : ''}${value ~/ 100}'
      '.${(value % 100).toString().padLeft(2, '0')}';
}
