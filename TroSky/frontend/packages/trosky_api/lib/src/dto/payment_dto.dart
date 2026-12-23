// Payments, the wallet and saved payment methods, field for field as in
// backend/app/schemas/payment.py.

import 'package:freezed_annotation/freezed_annotation.dart';

import 'json_decimal.dart';

part 'payment_dto.freezed.dart';
part 'payment_dto.g.dart';

/// `PaymentChannel` (backend/app/providers/payments/base.py). Only
/// [mtnMomo], [wallet] and [cash] are live; the others answer that the
/// channel is unavailable (G11). [cash] is handed to the driver, never
/// saved as a method nor used to top up. A channel added later reads as
/// [card].
@JsonEnum(fieldRename: FieldRename.snake)
enum PaymentChannel {
  mtnMomo,
  telecelCash,
  airteltigoMoney,
  card,
  wallet,
  cash,
}

/// `PaymentStatus` (backend/app/models/payments.py). A mobile money
/// payment is [processing] until its provider answers.
@JsonEnum(fieldRename: FieldRename.snake)
enum PaymentStatus {
  pending,
  processing,
  successful,
  failed,
  cancelled,
  refunded,
  partiallyRefunded,
}

@JsonEnum(fieldRename: FieldRename.snake)
enum PaymentPurpose { bookingPayment, walletTopup }

/// `PaymentResponse`. Money stays exactly as sent ("16.50").
@freezed
abstract class PaymentResponse with _$PaymentResponse {
  const factory PaymentResponse({
    required String id,
    String? bookingId,
    @JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment)
    required PaymentPurpose purpose,
    @JsonKey(unknownEnumValue: PaymentChannel.card)
    required PaymentChannel channel,
    @JsonKey(unknownEnumValue: PaymentStatus.processing)
    required PaymentStatus status,
    @JsonKey(fromJson: decimalString) required String amount,
    required String currency,
    @JsonKey(fromJson: decimalString) required String refundedAmount,
    String? providerReference,

    /// Why it failed ("Customer declined the payment prompt.").
    String? failureReason,
    DateTime? initiatedAt,
    DateTime? completedAt,
    required DateTime createdAt,
  }) = _PaymentResponse;

  factory PaymentResponse.fromJson(Map<String, dynamic> json) =>
      _$PaymentResponseFromJson(json);
}

/// `PayBookingRequest` for `POST /bookings/{id}/pay`: a saved method, or a
/// channel (with the number to charge for mobile money).
@freezed
abstract class PayBookingRequest with _$PayBookingRequest {
  const factory PayBookingRequest({
    String? paymentMethodId,
    PaymentChannel? channel,
    String? payerPhoneNumber,
  }) = _PayBookingRequest;

  factory PayBookingRequest.fromJson(Map<String, dynamic> json) =>
      _$PayBookingRequestFromJson(json);
}

/// `CashOption`: whether this booking can be paid in cash.
@freezed
abstract class CashOptionResponse with _$CashOptionResponse {
  const factory CashOptionResponse({
    required bool available,

    /// Why not (`CASH_OFF`, `CASH_TOO_MANY_SEATS`, `CASH_ALREADY_OPEN`,
    /// `CASH_UNPAID_BEFORE`, `CASH_NOT_TAKEN_BY_DRIVER`,
    /// `CASH_TRIP_OVER`); null when it can.
    String? code,

    /// The same in words, in English. Shown only for a [code] the app
    /// doesn't know.
    String? reason,

    /// What the driver is handed: no discount.
    @JsonKey(fromJson: decimalString) required String total,
  }) = _CashOptionResponse;

  factory CashOptionResponse.fromJson(Map<String, dynamic> json) =>
      _$CashOptionResponseFromJson(json);
}

/// `PaymentOptionsResponse` from `GET /bookings/{id}/payment-options`: what
/// the booking costs each way. MoMo, card and the wallet cost
/// [digitalTotal], [digitalDiscount] less than cash.
@freezed
abstract class PaymentOptionsResponse with _$PaymentOptionsResponse {
  const factory PaymentOptionsResponse({
    required String currency,
    @JsonKey(fromJson: decimalString) required String digitalDiscount,
    @JsonKey(fromJson: decimalString) required String digitalTotal,
    required CashOptionResponse cash,
  }) = _PaymentOptionsResponse;

  factory PaymentOptionsResponse.fromJson(Map<String, dynamic> json) =>
      _$PaymentOptionsResponseFromJson(json);
}

/// `WalletTopupRequest` for `POST /wallet/topups`: either a saved
/// payment method or a (channel, phone) pair, plus the amount.
@freezed
abstract class WalletTopupRequest with _$WalletTopupRequest {
  const factory WalletTopupRequest({
    required String amount,
    String? paymentMethodId,
    PaymentChannel? channel,
    String? payerPhoneNumber,
  }) = _WalletTopupRequest;

  factory WalletTopupRequest.fromJson(Map<String, dynamic> json) =>
      _$WalletTopupRequestFromJson(json);
}

/// `WalletResponse` from `GET /wallet`.
@freezed
abstract class WalletResponse with _$WalletResponse {
  const factory WalletResponse({
    @JsonKey(fromJson: decimalString) required String balance,
    required String currency,
  }) = _WalletResponse;

  factory WalletResponse.fromJson(Map<String, dynamic> json) =>
      _$WalletResponseFromJson(json);
}

/// `PaymentMethodResponse`: a saved mobile money number.
@freezed
abstract class PaymentMethodResponse with _$PaymentMethodResponse {
  const factory PaymentMethodResponse({
    required String id,
    @JsonKey(unknownEnumValue: PaymentChannel.card)
    required PaymentChannel channel,

    /// "+23324•••4567".
    required String maskedNumber,
    String? label,
    required bool isDefault,
    required DateTime createdAt,
  }) = _PaymentMethodResponse;

  factory PaymentMethodResponse.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodResponseFromJson(json);
}

/// `PaymentMethodCreateRequest` for `POST /users/me/payment-methods`.
@freezed
abstract class PaymentMethodCreateRequest with _$PaymentMethodCreateRequest {
  const factory PaymentMethodCreateRequest({
    required PaymentChannel channel,
    required String phoneNumber,
    String? label,
    @Default(false) bool isDefault,
  }) = _PaymentMethodCreateRequest;

  factory PaymentMethodCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodCreateRequestFromJson(json);
}

/// `PaymentMethodUpdateRequest` for `PATCH /users/me/payment-methods/{id}`:
/// rename a method or make it the default.
@freezed
abstract class PaymentMethodUpdateRequest with _$PaymentMethodUpdateRequest {
  const factory PaymentMethodUpdateRequest({String? label, bool? isDefault}) =
      _PaymentMethodUpdateRequest;

  factory PaymentMethodUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodUpdateRequestFromJson(json);
}

/// `WalletEntryType`. Every wallet transaction is one or the other.
@JsonEnum(fieldRename: FieldRename.snake)
enum WalletEntryType { credit, debit }

/// `WalletReferenceType` — the "kind" of each ledger entry. Drives the
/// P-17 icon + copy for a row.
@JsonEnum(fieldRename: FieldRename.snake)
enum WalletReferenceType {
  bookingPayment,
  walletTopup,
  refund,
  adminAdjustment,
  tripEarning,
  withdrawal,

  /// Cash a driver took for a trip, set against the share credited for it:
  /// what is left to TroSky comes out of the driver's balance.
  cashCollected,
}

/// `WalletTransactionResponse` from `GET /wallet/transactions`. Append-only
/// ledger: every row is a completed fact, no `status` field. Pending/failed
/// state for a top-up lives on the matching `/payments` row.
@freezed
abstract class WalletTransactionResponse with _$WalletTransactionResponse {
  const factory WalletTransactionResponse({
    required String id,
    @JsonKey(unknownEnumValue: WalletEntryType.debit)
    required WalletEntryType entryType,
    @JsonKey(fromJson: decimalString) required String amount,
    @JsonKey(fromJson: decimalString) required String balanceAfter,
    @JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment)
    required WalletReferenceType referenceType,

    /// Points to the booking for `tripEarning` and `cashCollected`, to the
    /// payment for `bookingPayment`, to the refund request for `refund`, to the withdrawal
    /// for `withdrawal`.
    String? referenceId,
    required String description,
    required DateTime createdAt,
  }) = _WalletTransactionResponse;

  factory WalletTransactionResponse.fromJson(Map<String, dynamic> json) =>
      _$WalletTransactionResponseFromJson(json);
}

/// `WithdrawalStatus` (backend/app/models/payments.py): a payout waits
/// for an admin ([pending]), then is paid out ([completed]) or not.
@JsonEnum(fieldRename: FieldRename.snake)
enum WithdrawalStatus { pending, approved, rejected, completed, failed }

/// `RequestWithdrawalRequest` for `POST /wallet/withdrawals`: a payout of
/// the caller's own wallet to a mobile money number. [amount] is a decimal
/// string with at most two places ("150.00").
@freezed
abstract class RequestWithdrawalRequest with _$RequestWithdrawalRequest {
  const factory RequestWithdrawalRequest({
    required String amount,
    required PaymentChannel channel,
    required String destinationPhoneNumber,
  }) = _RequestWithdrawalRequest;

  factory RequestWithdrawalRequest.fromJson(Map<String, dynamic> json) =>
      _$RequestWithdrawalRequestFromJson(json);
}

/// `WithdrawalResponse` (backend/app/schemas/withdrawal.py). The wallet is
/// debited only once an admin approves it.
@freezed
abstract class WithdrawalResponse with _$WithdrawalResponse {
  const factory WithdrawalResponse({
    required String id,
    required String userId,
    @JsonKey(fromJson: decimalString) required String amount,
    @JsonKey(unknownEnumValue: PaymentChannel.card)
    required PaymentChannel channel,
    required String destinationPhoneNumber,
    @JsonKey(unknownEnumValue: WithdrawalStatus.pending)
    required WithdrawalStatus status,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? decisionNotes,
    String? providerReference,
    String? failureReason,
    required DateTime createdAt,
  }) = _WithdrawalResponse;

  factory WithdrawalResponse.fromJson(Map<String, dynamic> json) =>
      _$WithdrawalResponseFromJson(json);
}
