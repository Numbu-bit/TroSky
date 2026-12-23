import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/paginated.dart';
import '../dto/payment_dto.dart';
import '../dto/payout_dto.dart';

/// Paying for bookings, the wallet and saved mobile money numbers
/// (backend/app/api/v1/bookings.py `pay`, payments.py, users.py).
abstract interface class PaymentRepository {
  /// `GET /bookings/{id}/payment-options`: the discount for paying in the
  /// app, and whether cash is taken. 404 from a backend without cash.
  Future<Result<PaymentOptionsResponse>> options(String bookingId);

  /// `POST /bookings/{id}/pay` for a booking that is `pending` (accepted,
  /// not paid). The wallet is debited at once: `successful`, the booking
  /// `confirmed`. Mobile money answers `processing`, the booking is
  /// `payment_pending`, until the payer approves; poll [sync].
  /// Cash answers `pending` with the booking `confirmed` at once: the
  /// driver takes the money on the trip.
  /// [idempotencyKey] makes a retry of the same tap return the same
  /// payment.
  ///
  /// 402 `INSUFFICIENT_WALLET_BALANCE`, 409 `BOOKING_NOT_PAYABLE` (not
  /// `pending`: already paying, paid, or ended), 409 `CASH_…`
  /// ([CashOptionResponse.code]), 404, 422.
  Future<Result<PaymentResponse>> pay(
    String bookingId,
    PayBookingRequest request, {
    required String idempotencyKey,
  });

  /// `POST /payments/{id}/sync`: asks the provider now. A failed payment
  /// puts its booking back to `pending`, to be paid again.
  Future<Result<PaymentResponse>> sync(String paymentId);

  /// `GET /payments/{id}`: one of the user's own payments (404 for
  /// anyone else's). Wallet uses it to find a trip payment's booking.
  Future<Result<PaymentResponse>> get(String paymentId);

  /// `GET /payments`: the signed-in user's payments, newest first.
  Future<Result<Paginated<PaymentResponse>>> list({
    int limit = 20,
    int offset = 0,
  });

  /// `POST /wallet/topups`: starts a top-up, through MoMo in sandbox
  /// (PR #53). `successful` or `processing` as for [pay]. 404 when the
  /// backend predates PR #53 (the tester menu hides the button then).
  Future<Result<PaymentResponse>> topUpWallet(
    WalletTopupRequest request, {
    required String idempotencyKey,
  });

  /// `GET /wallet`.
  Future<Result<WalletResponse>> wallet();

  /// `GET /users/me/payment-methods`: saved mobile money numbers.
  Future<Result<List<PaymentMethodResponse>>> methods();

  /// `POST /users/me/payment-methods`. 422 `VALIDATION_ERROR` for a number
  /// that isn't a valid mobile money number, 409 `CONFLICT` when it is
  /// saved already.
  Future<Result<PaymentMethodResponse>> addMethod(
    PaymentMethodCreateRequest request,
  );

  /// `PATCH /users/me/payment-methods/{id}`: rename a method or make it
  /// the default. To change the default, set `isDefault: true` on the
  /// new method; the backend clears the flag on the previous one.
  Future<Result<PaymentMethodResponse>> updateMethod(
    String methodId,
    PaymentMethodUpdateRequest request,
  );

  /// `DELETE /users/me/payment-methods/{id}`. If the removed one was the
  /// default, the backend promotes the newest remaining method.
  Future<Result<void>> deleteMethod(String methodId);

  /// `GET /wallet/transactions`: the signed-in user's wallet ledger,
  /// newest first. Optional [referenceType] narrows to one kind
  /// (`walletTopup`, `bookingPayment`, `refund`, …).
  Future<Result<Paginated<WalletTransactionResponse>>> transactions({
    WalletReferenceType? referenceType,
    int limit = 20,
    int offset = 0,
  });

  /// `POST /wallet/withdrawals`: asks for a payout of the caller's own
  /// wallet to a mobile money number. Nothing leaves the wallet until an
  /// admin approves it. [idempotencyKey] makes a retry of the same ask
  /// return the same payout (G40).
  ///
  /// 409 `PAYOUT_NUMBER_NOT_CONFIRMED`: prove the number with
  /// [sendPayoutNumberCode] and [confirmPayoutNumber], then send the same
  /// request again with the same key (G69).
  ///
  /// 409 `WITHDRAWAL_BELOW_MINIMUM`, `WITHDRAWAL_EXCEEDS_BALANCE`,
  /// `INVALID_WITHDRAWAL_CHANNEL`; 403 `WALLET_FROZEN`; 422.
  Future<Result<WithdrawalResponse>> requestWithdrawal(
    RequestWithdrawalRequest request, {
    required String idempotencyKey,
  });

  /// `POST /wallet/payout-number/send-code`: texts a code to the number, to
  /// prove it is the caller's. 429 within the cooldown.
  Future<Result<PayoutNumberCodeResponse>> sendPayoutNumberCode({
    required PaymentChannel channel,
    required String phoneNumber,
  });

  /// `POST /wallet/payout-number/confirm`: the number is saved as confirmed.
  /// 400 `OTP_INVALID` and the other code errors of `/auth/verify-otp`.
  Future<Result<PaymentMethodResponse>> confirmPayoutNumber({
    required PaymentChannel channel,
    required String phoneNumber,
    required String code,
  });

  /// `GET /wallet/held-earnings?earning_status=held`: the driver's pay waiting for
  /// the team because a ticket wasn't scanned.
  Future<Result<Paginated<HeldEarningResponse>>> heldEarnings({int limit = 50});

  /// `GET /wallet/withdrawals`: the caller's payouts, newest first.
  Future<Result<Paginated<WithdrawalResponse>>> withdrawals({
    int limit = 20,
    int offset = 0,
  });
}

/// [PaymentRepository] against the backend.
class LivePaymentRepository implements PaymentRepository {
  LivePaymentRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<PaymentOptionsResponse>> options(String bookingId) => apiCall(
    () => _dio.get<Object?>('/bookings/$bookingId/payment-options'),
    (data) => PaymentOptionsResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PaymentResponse>> pay(
    String bookingId,
    PayBookingRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/bookings/$bookingId/pay',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => PaymentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PaymentResponse>> sync(String paymentId) => apiCall(
    () => _dio.post<Object?>('/payments/$paymentId/sync'),
    (data) => PaymentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PaymentResponse>> get(String paymentId) => apiCall(
    () => _dio.get<Object?>('/payments/${Uri.encodeComponent(paymentId)}'),
    (data) => PaymentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<Paginated<PaymentResponse>>> list({
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/payments',
      queryParameters: {'limit': limit, 'offset': offset},
    ),
    (data) => Paginated.fromJson(jsonObject(data), PaymentResponse.fromJson),
  );

  @override
  Future<Result<PaymentResponse>> topUpWallet(
    WalletTopupRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/wallet/topups',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => PaymentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<WalletResponse>> wallet() => apiCall(
    () => _dio.get<Object?>('/wallet'),
    (data) => WalletResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<PaymentMethodResponse>>> methods() => apiCall(
    () => _dio.get<Object?>('/users/me/payment-methods'),
    (data) => [
      for (final item in data! as List<Object?>)
        PaymentMethodResponse.fromJson(jsonObject(item)),
    ],
  );

  @override
  Future<Result<PaymentMethodResponse>> addMethod(
    PaymentMethodCreateRequest request,
  ) => apiCall(
    () =>
        _dio.post<Object?>('/users/me/payment-methods', data: request.toJson()),
    (data) => PaymentMethodResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PaymentMethodResponse>> updateMethod(
    String methodId,
    PaymentMethodUpdateRequest request,
  ) => apiCall(
    () => _dio.patch<Object?>(
      '/users/me/payment-methods/$methodId',
      data: request.toJson(),
    ),
    (data) => PaymentMethodResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<void>> deleteMethod(String methodId) => apiCall(
    () => _dio.delete<Object?>('/users/me/payment-methods/$methodId'),
    (_) {},
  );

  @override
  Future<Result<Paginated<WalletTransactionResponse>>> transactions({
    WalletReferenceType? referenceType,
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/wallet/transactions',
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (referenceType != null)
          'reference_type': _referenceTypeParam(referenceType),
      },
    ),
    (data) => Paginated.fromJson(
      jsonObject(data),
      WalletTransactionResponse.fromJson,
    ),
  );

  @override
  Future<Result<WithdrawalResponse>> requestWithdrawal(
    RequestWithdrawalRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/wallet/withdrawals',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => WithdrawalResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PayoutNumberCodeResponse>> sendPayoutNumberCode({
    required PaymentChannel channel,
    required String phoneNumber,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/wallet/payout-number/send-code',
      data: {'channel': _channelParam(channel), 'phone_number': phoneNumber},
    ),
    (data) => PayoutNumberCodeResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<PaymentMethodResponse>> confirmPayoutNumber({
    required PaymentChannel channel,
    required String phoneNumber,
    required String code,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/wallet/payout-number/confirm',
      data: {
        'channel': _channelParam(channel),
        'phone_number': phoneNumber,
        'code': code,
      },
    ),
    (data) => PaymentMethodResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<Paginated<HeldEarningResponse>>> heldEarnings({
    int limit = 50,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/wallet/held-earnings',
      queryParameters: {'earning_status': 'held', 'limit': limit},
    ),
    (data) =>
        Paginated.fromJson(jsonObject(data), HeldEarningResponse.fromJson),
  );

  @override
  Future<Result<Paginated<WithdrawalResponse>>> withdrawals({
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/wallet/withdrawals',
      queryParameters: {'limit': limit, 'offset': offset},
    ),
    (data) => Paginated.fromJson(jsonObject(data), WithdrawalResponse.fromJson),
  );
}

/// Snake-case value of a payment channel, as the backend spells it.
String _channelParam(PaymentChannel channel) => switch (channel) {
  PaymentChannel.mtnMomo => 'mtn_momo',
  PaymentChannel.telecelCash => 'telecel_cash',
  PaymentChannel.airteltigoMoney => 'airteltigo_money',
  PaymentChannel.card => 'card',
  PaymentChannel.wallet => 'wallet',
  PaymentChannel.cash => 'cash',
};

/// Snake-case value for `reference_type` query param. Keeps the DTO's
/// enum map internal; the backend expects the literal snake_case value.
String _referenceTypeParam(WalletReferenceType type) => switch (type) {
  WalletReferenceType.bookingPayment => 'booking_payment',
  WalletReferenceType.walletTopup => 'wallet_topup',
  WalletReferenceType.refund => 'refund',
  WalletReferenceType.adminAdjustment => 'admin_adjustment',
  WalletReferenceType.tripEarning => 'trip_earning',
  WalletReferenceType.withdrawal => 'withdrawal',
  WalletReferenceType.cashCollected => 'cash_collected',
};
