import 'dart:typed_data';

import 'package:trosky_core/trosky_core.dart';

import '../client/interceptors.dart';
import '../dto/auth_dto.dart';
import '../dto/booking_dto.dart';
import '../dto/driver_dto.dart';
import '../dto/driver_trip_dto.dart';
import '../dto/favourite_place_dto.dart';
import '../dto/fleet_dto.dart';
import '../dto/notification_dto.dart';
import '../dto/paginated.dart';
import '../dto/payment_dto.dart';
import '../dto/payout_dto.dart';
import '../dto/route_dto.dart';
import '../dto/safety_dto.dart';
import '../dto/ticket_dto.dart';
import '../dto/tracking_dto.dart';
import '../dto/user_dto.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/driver_repository.dart';
import '../repositories/fleet_repository.dart';
import '../repositories/payment_repository.dart';
import '../repositories/route_repository.dart';
import '../repositories/safety_repository.dart';
import '../repositories/ticket_repository.dart';
import '../repositories/tracking_repository.dart';
import '../repositories/user_repository.dart';
import 'mock_backend.dart';
import 'mock_driver_world.dart';
import 'mock_fleet_world.dart';

/// Runs an authenticated [MockBackend] call the way the live client does:
/// with the current access token, refreshing once on an expired token.
Future<Result<T>> _authenticated<T>(
  SessionTokens tokens,
  Duration latency,
  Result<T> Function(String? accessToken) call,
) async {
  if (latency > Duration.zero) await Future<void>.delayed(latency);
  final first = call(tokens.accessToken);
  if (first.failureOrNull?.code != 'UNAUTHORIZED' ||
      tokens.accessToken == null) {
    return first;
  }
  final refreshed = await tokens.refresh();
  return switch (refreshed) {
    Ok(:final value) => call(value),
    Err(:final failure) => Err(failure),
  };
}

/// [AuthRepository] on a [MockBackend] (`API_MODE=mock`).
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;

  /// How long each call takes, to see loading states.
  final Duration latency;

  Future<Result<T>> _call<T>(Result<T> Function() call) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return call();
  }

  @override
  Future<Result<RegisterResponse>> register(RegisterRequest request) =>
      _call(() => _backend.register(request));

  @override
  Future<Result<MessageResponse>> verifyOtp(VerifyOtpRequest request) =>
      _call(() => _backend.verifyOtp(request));

  @override
  Future<Result<MessageResponse>> resendOtp(ResendOtpRequest request) =>
      _call(() => _backend.resendOtp(request));

  @override
  Future<Result<TokenPairResponse>> login(LoginRequest request) =>
      _call(() => _backend.login(request));

  @override
  Future<Result<TokenPairResponse>> otpLogin(OtpLoginRequest request) =>
      _call(() => _backend.otpLogin(request));

  @override
  Future<Result<TokenPairResponse>> refresh(RefreshRequest request) =>
      _call(() => _backend.refresh(request));

  @override
  Future<Result<void>> logout() =>
      _authenticated(_tokens(), latency, _backend.logout);

  // Step 20: password reset. Mock mode returns a generic success so the
  // UI can be exercised without touching the live backend; replace with
  // _backend methods when mock seed data gets a reset flow.
  @override
  Future<Result<MessageResponse>> forgotPassword(
    ForgotPasswordRequest request,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return const Ok(
      MessageResponse(
        message: 'If an account exists, a reset code has been sent.',
      ),
    );
  }

  @override
  Future<Result<MessageResponse>> resetPassword(
    ResetPasswordRequest request,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return const Ok(MessageResponse(message: 'Password reset successfully.'));
  }
}

/// [UserRepository] on a [MockBackend] (`API_MODE=mock`).
class MockUserRepository implements UserRepository {
  MockUserRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  @override
  Future<Result<UserResponse>> getMe() =>
      _authenticated(_tokens(), latency, _backend.getMe);

  @override
  Future<Result<List<FavouriteRouteResponse>>> listFavouriteRoutes() =>
      _authenticated(_tokens(), latency, _backend.listFavouriteRoutes);

  @override
  Future<Result<FavouriteRouteResponse>> addFavouriteRoute(
    FavouriteRouteCreateRequest request,
  ) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.addFavouriteRoute(token, request),
  );

  // Step 20: PATCH /users/me + DELETE /users/me. The mock backend doesn't
  // track profile edits or deletion; these return a NOT_IMPLEMENTED error
  // so the Profile UI shows an offline-style line in mock mode. Live is
  // the target.
  @override
  Future<Result<UserResponse>> updateMe(
    UserProfileUpdateRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Profile editing is not available in mock mode.',
    ),
  );

  @override
  Future<Result<MessageResponse>> deleteAccount(
    AccountDeletionRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Account deletion is not available in mock mode.',
    ),
  );

  // Step 21/B4: change-password + change-email. The mock backend
  // doesn't track account mutations; returning NOT_IMPLEMENTED matches
  // how updateMe / deleteAccount behave in mock mode. Live is the
  // target for both; widget tests supply their own fakes.
  @override
  Future<Result<MessageResponse>> changePassword(
    ChangePasswordRequest request, {
    required String idempotencyKey,
  }) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Changing the password is not available in mock mode.',
    ),
  );

  @override
  Future<Result<EmailChangeStartedResponse>> changeEmail(
    ChangeEmailRequest request, {
    required String idempotencyKey,
  }) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Changing the email is not available in mock mode.',
    ),
  );

  @override
  Future<Result<UserResponse>> confirmEmailChange(
    ChangeEmailConfirmRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Confirming the email change is not available in mock mode.',
    ),
  );

  // Step 20/B: DELETE /users/me/favourite-routes/{id} +
  // notification-preferences GET/PATCH. The mock backend doesn't track
  // either today; returning NOT_IMPLEMENTED keeps mock mode honest and
  // widget tests supply their own fakes.
  @override
  Future<Result<void>> deleteFavouriteRoute(String favouriteId) async =>
      const Err(
        UnknownFailure(
          code: 'NOT_IMPLEMENTED',
          message: 'Deleting favourites is not available in mock mode.',
        ),
      );

  @override
  Future<Result<NotificationPreferencesResponse>>
  notificationPreferences() async => Ok(
    const NotificationPreferencesResponse(
      pushEnabled: true,
      smsEnabled: true,
      emailEnabled: true,
      bookingUpdatesEnabled: true,
      paymentEnabled: true,
      promotionsEnabled: false,
      promotionalOptIn: false,
    ),
  );

  @override
  Future<Result<NotificationPreferencesResponse>> updateNotificationPreferences(
    NotificationPreferencesUpdateRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message:
          'Updating notification preferences is not available in mock mode.',
    ),
  );

  // Step 21/close-stubs-C: favourite-places. Mock mode returns an
  // empty list and NOT_IMPLEMENTED for the mutations so widget tests
  // supply their own fakes.
  @override
  Future<Result<List<FavouritePlaceResponse>>> listFavouritePlaces() async =>
      const Ok([]);

  @override
  Future<Result<FavouritePlaceResponse>> addFavouritePlace(
    FavouritePlaceCreateRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Adding places is not available in mock mode.',
    ),
  );

  @override
  Future<Result<FavouritePlaceResponse>> updateFavouritePlace(
    String placeId,
    FavouritePlaceUpdateRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Editing places is not available in mock mode.',
    ),
  );

  @override
  Future<Result<void>> deleteFavouritePlace(String placeId) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Deleting places is not available in mock mode.',
    ),
  );
}

/// [DriverRepository] on a [MockBackend] (`API_MODE=mock`).
class MockDriverRepository implements DriverRepository {
  MockDriverRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  @override
  Future<Result<DriverResponse>> getMe() =>
      _authenticated(_tokens(), latency, _backend.getDriverMe);

  @override
  Future<Result<DriverResponse>> register(DriverRegisterRequest request) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.registerDriver(token, request),
      );

  @override
  Future<Result<DriverRatingSummaryResponse>> ratingSummary() =>
      _authenticated(_tokens(), latency, _backend.driverRatingSummary);

  @override
  Future<Result<DriverPerformanceResponse>> performance({int days = 30}) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.driverPerformance(token, days),
      );

  @override
  Future<Result<List<VehicleDocumentResponse>>> myDocuments() =>
      _authenticated(_tokens(), latency, _backend.driverDocuments);

  @override
  Future<Result<VehicleDocumentResponse>> uploadMyDocument({
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
    DocumentSide? side,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.uploadDriverDocument(
      token,
      documentType: documentType,
      size: bytes.length,
      filename: filename,
      contentType: contentType,
      expiryDate: expiryDate,
      side: side,
    ),
  );

  @override
  Future<Result<InsuranceStandingResponse>> myInsurance() =>
      _authenticated(_tokens(), latency, _backend.driverInsurance);

  @override
  Future<Result<List<DriverAssignmentResponse>>> myAssignments() =>
      _authenticated(_tokens(), latency, _backend.driverAssignments);

  @override
  Future<Result<DriverAvailabilityResponse>> setAvailability({
    required bool online,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.setDriverAvailability(token, online: online),
  );
}

/// [DriverTripRepository] on a [MockBackend] (`API_MODE=mock`): the seeded
/// driver's day (see mock_driver_world.dart).
class MockDriverTripRepository implements DriverTripRepository {
  MockDriverTripRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  Future<Result<T>> _run<T>(Result<T> Function(MockDriverWorld world) call) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.asDriver(token, (world, _) => call(world)),
      );

  @override
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) => _run(
    (w) => w.myTrips(
      statuses: statuses,
      from: day ?? from,
      to: day ?? to,
      latestFirst: latestFirst,
      limit: limit,
      offset: offset,
    ),
  );

  @override
  Future<Result<Paginated<BookingRequestResponse>>> bookingRequests({
    String? tripId,
    int limit = 20,
    int offset = 0,
  }) => _run(
    (w) => w.bookingRequests(tripId: tripId, limit: limit, offset: offset),
  );

  @override
  Future<Result<TripAnswerResponse>> acceptTrip(String tripId) =>
      _run((w) => w.answerTrip(tripId, accept: true));

  @override
  Future<Result<TripAnswerResponse>> declineTrip(
    String tripId,
    DeclineRequest request,
  ) => _run((w) => w.answerTrip(tripId, accept: false, reason: request.reason));

  @override
  Future<Result<BookingStatus>> acceptBooking(
    String tripId,
    String bookingId,
  ) => _run((w) => w.answerBooking(tripId, bookingId, accept: true));

  @override
  Future<Result<void>> declineBooking(
    String tripId,
    String bookingId,
    DeclineRequest request,
  ) async {
    final answered = await _run(
      (w) => w.answerBooking(
        tripId,
        bookingId,
        accept: false,
        reason: request.reason,
      ),
    );
    return answered.map((_) {});
  }

  @override
  Future<Result<TripStateResponse>> start(String tripId) =>
      _run((w) => w.move(tripId, TripStatus.inProgress));

  @override
  Future<Result<TripStateResponse>> pause(
    String tripId, [
    PauseTripRequest request = const PauseTripRequest(),
  ]) => _run((w) => w.move(tripId, TripStatus.paused));

  @override
  Future<Result<TripStateResponse>> resume(String tripId) =>
      _run((w) => w.move(tripId, TripStatus.inProgress));

  @override
  Future<Result<TripStateResponse>> end(
    String tripId, [
    EndTripRequest request = const EndTripRequest(),
  ]) => _run((w) => w.move(tripId, TripStatus.completed));

  @override
  Future<Result<LiveLocationResponse>> reportLocation(
    String tripId,
    LocationPingRequest request,
  ) => _run((w) => w.ping(tripId, request));

  @override
  Future<Result<TicketResponse>> validateTicket(
    String tripId,
    ValidateTicketRequest request,
  ) {
    if ((request.qrToken == null) == (request.ticketReference == null)) {
      throw ArgumentError('Send either qrToken or ticketReference.');
    }
    return _run((w) => w.validate(tripId, request));
  }

  @override
  Future<Result<BoardingCodeResponse>> boardingCode(String tripId) =>
      _run((world) => world.boardingCode(tripId));

  @override
  Future<Result<List<ManifestEntryResponse>>> manifest(String tripId) =>
      _run((w) => w.manifest(tripId));

  @override
  Future<Result<CashAnswerResponse>> recordCash(
    String tripId,
    String bookingId, {
    required bool received,
  }) => _run((w) => w.recordCash(tripId, bookingId, received: received));

  @override
  Future<Result<AlightResponse>> alight(
    String tripId,
    String bookingPassengerId,
  ) => _run((w) => w.alight(tripId, bookingPassengerId));

  @override
  Future<Result<NoShowResponse>> noShow(
    String tripId,
    String bookingPassengerId,
  ) => _run((w) => w.noShow(tripId, bookingPassengerId));

  @override
  Future<Result<void>> ratePassenger(
    String tripId,
    String bookingId,
    RatePassengerRequest request,
  ) => _run((w) => w.ratePassenger(tripId, bookingId));

  @override
  Future<Result<EarningsSummaryResponse>> earnings({
    EarningsPeriod period = EarningsPeriod.week,
    DateTime? from,
    DateTime? to,
  }) => _run((w) => w.earnings(period: period, from: from, to: to));

  @override
  Future<Result<Paginated<EarningsTripResponse>>> earningsTrips({
    DateTime? from,
    DateTime? to,
    int limit = 20,
    int offset = 0,
  }) => _run(
    (w) => w.earningsTrips(from: from, to: to, limit: limit, offset: offset),
  );
  @override
  Future<Result<TripPaymentsResponse>> tripPayments(String tripId) =>
      _run((w) => w.tripPayments(tripId));
}

/// [RouteRepository] on a [MockBackend] (`API_MODE=mock`).
class MockRouteRepository implements RouteRepository {
  MockRouteRepository(this._backend, {this.latency = Duration.zero});

  final MockBackend _backend;
  final Duration latency;

  @override
  Future<Result<List<NearbyStopResponse>>> nearbyStops({
    required double latitude,
    required double longitude,
    int? radiusM,
    int? limit,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.nearbyStops(
      latitude: latitude,
      longitude: longitude,
      radiusM: radiusM,
      limit: limit,
    );
  }

  @override
  Future<Result<List<StopResponse>>> searchStops(
    String query, {
    int limit = 20,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.searchStops(query, limit: limit);
  }

  @override
  Future<Result<Paginated<TripSearchResultResponse>>> searchTrips(
    TripSearchQuery query,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.searchTrips(query);
  }

  @override
  Future<Result<TripSeatsResponse>> tripSeats(
    String tripId, {
    String? originStopId,
    String? destinationStopId,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.tripSeats(tripId);
  }

  @override
  Future<Result<TripDetailResponse>> trip(String tripId) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.tripDetail(tripId);
  }

  @override
  Future<Result<FareQuoteResponse>> fareQuote(
    String tripId, {
    String? originStopId,
    String? destinationStopId,
    int seats = 1,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _backend.fareQuote(
      tripId,
      originStopId: originStopId,
      destinationStopId: destinationStopId,
      seats: seats,
    );
  }
}

/// [BookingRepository] on a [MockBackend] (`API_MODE=mock`).
class MockBookingRepository implements BookingRepository {
  MockBookingRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  /// The booking made for each idempotency key, as the backend keeps it.
  final Map<String, String> _byKey = {};

  @override
  Future<Result<BookingResponse>> create(
    BookingCreateRequest request, {
    required String idempotencyKey,
  }) => _authenticated(_tokens(), latency, (token) {
    if (_byKey[idempotencyKey] case final id?) {
      return _backend.getBooking(token, id);
    }
    final result = _backend.createBooking(token, request);
    if (result case Ok(:final value)) _byKey[idempotencyKey] = value.id;
    return result;
  });

  @override
  Future<Result<Paginated<BookingResponse>>> list({
    List<BookingStatus>? statuses,
    bool? upcoming,
    int limit = 20,
    int offset = 0,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.listBookings(
      token,
      statuses: statuses,
      upcoming: upcoming,
      limit: limit,
      offset: offset,
    ),
  );

  @override
  Future<Result<BookingSummaryResponse>> summary({String? month}) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.bookingSummary(token, month: month),
      );

  @override
  Future<Result<BookingResponse>> get(String bookingId) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.getBooking(token, bookingId),
  );

  @override
  Future<Result<BookingResponse>> cancel(
    String bookingId, {
    CancelReason? reason,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.cancelBooking(token, bookingId, reason: reason),
  );

  /// Ratings by booking id: one each, as on the backend.
  final Map<String, RatingResponse> _ratings = {};

  @override
  Future<Result<RatingResponse>> rate(
    String bookingId,
    RateBookingRequest request,
  ) async {
    if (_ratings.containsKey(bookingId)) {
      return const Err(
        ConflictFailure(
          code: 'ALREADY_RATED',
          message: 'This booking has already been rated.',
        ),
      );
    }
    final booking = await get(bookingId);
    return booking.map(
      (booking) => _ratings[bookingId] = RatingResponse(
        id: 'rating-$bookingId',
        bookingId: bookingId,
        tripId: booking.tripId,
        score: request.score,
        comment: request.comment,
        safety: request.safety,
        cleanliness: request.cleanliness,
        professionalism: request.professionalism,
        timeliness: request.timeliness,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<Result<RatingResponse>> getRating(String bookingId) async =>
      switch (_ratings[bookingId]) {
        final rating? => Ok(rating),
        null => const Err(
          NotFoundFailure(
            code: 'NOT_FOUND',
            message: 'This booking has not been rated.',
          ),
        ),
      };

  /// Mock mode has no PDF: the app shares the receipt as text.
  @override
  Future<Result<Uint8List>> receipt(String bookingId) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Receipts need the live backend.',
    ),
  );

  // Step 21/close-stubs-C: booking share links. Mock mode returns
  // NOT_IMPLEMENTED so widget tests supply their own fakes.
  @override
  Future<Result<TripShareLinkResponse>> mintShareLink(String bookingId) async =>
      const Err(
        UnknownFailure(
          code: 'NOT_IMPLEMENTED',
          message: 'Share links are not available in mock mode.',
        ),
      );

  @override
  Future<Result<void>> revokeShareLinks(String bookingId) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Revoking share links is not available in mock mode.',
    ),
  );
}

/// [PaymentRepository] against the in-memory [MockBackend]: the wallet pays
/// at once; mobile money is approved after [MockBackend.momoApproveAfter],
/// declined for numbers ending 0000, unanswered for numbers ending 9999.
class MockPaymentRepository implements PaymentRepository {
  MockPaymentRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  @override
  Future<Result<PaymentOptionsResponse>> options(String bookingId) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.paymentOptions(token, bookingId),
      );

  @override
  Future<Result<PaymentResponse>> pay(
    String bookingId,
    PayBookingRequest request, {
    required String idempotencyKey,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.payBooking(
      token,
      bookingId,
      request,
      idempotencyKey: idempotencyKey,
    ),
  );

  @override
  Future<Result<PaymentResponse>> sync(String paymentId) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.syncPayment(token, paymentId),
  );

  @override
  Future<Result<PaymentResponse>> get(String paymentId) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.getPayment(token, paymentId),
  );

  @override
  Future<Result<Paginated<PaymentResponse>>> list({
    int limit = 20,
    int offset = 0,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.listPayments(token, limit: limit, offset: offset),
  );

  @override
  Future<Result<PaymentResponse>> topUpWallet(
    WalletTopupRequest request, {
    required String idempotencyKey,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.createWalletTopup(token, request),
  );

  @override
  Future<Result<WalletResponse>> wallet() =>
      _authenticated(_tokens(), latency, _backend.getWallet);

  @override
  Future<Result<List<PaymentMethodResponse>>> methods() =>
      _authenticated(_tokens(), latency, _backend.listPaymentMethods);

  @override
  Future<Result<PaymentMethodResponse>> addMethod(
    PaymentMethodCreateRequest request,
  ) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.addPaymentMethod(token, request),
  );

  // Step 18 added these three. Mock mode shows the empty/no-op state; the
  // live app is the target. Widget tests use their own repository fakes.
  @override
  Future<Result<PaymentMethodResponse>> updateMethod(
    String methodId,
    PaymentMethodUpdateRequest request,
  ) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Managing saved methods is not yet available in mock mode.',
    ),
  );

  @override
  Future<Result<void>> deleteMethod(String methodId) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Managing saved methods is not yet available in mock mode.',
    ),
  );

  @override
  Future<Result<Paginated<WalletTransactionResponse>>> transactions({
    WalletReferenceType? referenceType,
    int limit = 20,
    int offset = 0,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(
      Paginated(items: const [], total: 0, limit: limit, offset: offset),
    );
  }

  @override
  Future<Result<WithdrawalResponse>> requestWithdrawal(
    RequestWithdrawalRequest request, {
    required String idempotencyKey,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.requestWithdrawal(
      token,
      request,
      idempotencyKey: idempotencyKey,
    ),
  );

  @override
  Future<Result<PayoutNumberCodeResponse>> sendPayoutNumberCode({
    required PaymentChannel channel,
    required String phoneNumber,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.sendPayoutNumberCode(token, phoneNumber),
  );

  @override
  Future<Result<PaymentMethodResponse>> confirmPayoutNumber({
    required PaymentChannel channel,
    required String phoneNumber,
    required String code,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.confirmPayoutNumber(token, channel, phoneNumber, code),
  );

  @override
  Future<Result<Paginated<HeldEarningResponse>>> heldEarnings({
    int limit = 50,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.listHeldEarnings(token, limit: limit),
  );

  @override
  Future<Result<Paginated<WithdrawalResponse>>> withdrawals({
    int limit = 20,
    int offset = 0,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.listWithdrawals(token, limit: limit, offset: offset),
  );
}

/// [TrackingRepository] on a [MockBackend] (`API_MODE=mock`): invented
/// vehicles, for mock mode only (decision 14).
class MockTrackingRepository implements TrackingRepository {
  MockTrackingRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  @override
  Future<Result<List<NearbyVehicleResponse>>> nearbyVehicles({
    required double latitude,
    required double longitude,
    required int radiusM,
    int limit = 20,
  }) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.nearbyVehicles(
      token,
      latitude: latitude,
      longitude: longitude,
      radiusM: radiusM,
      limit: limit,
    ),
  );

  @override
  Future<Result<LiveLocationResponse>> tripLocation(String tripId) async =>
      const Err(
        UnknownFailure(
          code: 'NOT_IMPLEMENTED',
          message: 'Live tracking is not yet available in mock mode.',
        ),
      );

  @override
  Future<Result<EtaResponse>> tripEta(
    String tripId, {
    String? destinationStopId,
  }) async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Live tracking is not yet available in mock mode.',
    ),
  );

  @override
  Future<Result<String>> webSocketTicket() async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Live tracking is not yet available in mock mode.',
    ),
  );
}

/// [SafetyRepository] on a [MockBackend]. Mock mode doesn't actually
/// trigger SOS or file incidents; replies look like a real success so
/// the P-12/P-13 UI has something to confirm against in demo mode.
class MockSafetyRepository implements SafetyRepository {
  MockSafetyRepository({required this.tokens, this.latency = Duration.zero});
  final SessionTokens Function() tokens;
  final Duration latency;

  SosAlertResponse _fakeAlert({String? tripId}) => SosAlertResponse(
    id: 'mock-sos-${DateTime.now().microsecondsSinceEpoch}',
    tripId: tripId,
    triggeredBy: 'mock-user',
    status: SosAlertStatus.active,
    createdAt: DateTime.now().toUtc(),
  );

  IncidentResponse _fakeIncident(String tripId, ReportIncidentRequest req) =>
      IncidentResponse(
        id: 'mock-incident-${DateTime.now().microsecondsSinceEpoch}',
        tripId: tripId,
        reportedBy: 'mock-user',
        incidentType: req.incidentType,
        severity: req.severity ?? IncidentSeverity.medium,
        description: req.description,
        status: IncidentStatus.reported,
        createdAt: DateTime.now().toUtc(),
      );

  @override
  Future<Result<SosAlertResponse>> triggerTripSos(
    String tripId,
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(_fakeAlert(tripId: tripId));
  }

  @override
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(_fakeAlert());
  }

  @override
  Future<Result<SosAlertResponse>> markSosSafe(String alertId) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(
      _fakeAlert().copyWith(
        id: alertId,
        status: SosAlertStatus.resolved,
        resolvedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(_fakeIncident(tripId, request));
  }

  @override
  Future<Result<ComplaintResponse>> fileComplaint(
    FileComplaintRequest request,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final filed = ComplaintResponse(
      id: 'mock-complaint-${DateTime.now().microsecondsSinceEpoch}',
      category: request.category,
      status: ComplaintStatus.open,
      subject: request.subject,
      description: request.description,
      bookingId: request.bookingId,
      createdAt: DateTime.now().toUtc(),
    );
    _complaints.insert(0, filed);
    return Ok(filed);
  }

  /// What was reported in this run of the app, newest first.
  final List<ComplaintResponse> _complaints = [];

  @override
  Future<Result<Paginated<ComplaintResponse>>> complaints({
    int limit = 20,
    int offset = 0,
  }) async => Ok(
    Paginated(
      items: _complaints.skip(offset).take(limit).toList(),
      total: _complaints.length,
      limit: limit,
      offset: offset,
    ),
  );

  @override
  Future<Result<ComplaintResponse>> complaint(String complaintId) async {
    for (final c in _complaints) {
      if (c.id == complaintId) return Ok(c);
    }
    return const Err(
      UnknownFailure(code: 'NOT_FOUND', message: 'Complaint not found.'),
    );
  }

  /// What was written back in this run of the app, by complaint.
  final Map<String, List<ComplaintMessageResponse>> _replies = {};

  @override
  Future<Result<List<ComplaintMessageResponse>>> complaintMessages(
    String complaintId,
  ) async => Ok([...?_replies[complaintId]]);

  @override
  Future<Result<ComplaintMessageResponse>> replyToComplaint(
    String complaintId,
    String body,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final reply = ComplaintMessageResponse(
      id: 'mock-reply-${DateTime.now().microsecondsSinceEpoch}',
      body: body,
      fromSupport: false,
      createdAt: DateTime.now().toUtc(),
    );
    (_replies[complaintId] ??= []).add(reply);
    return Ok(reply);
  }

  @override
  Future<Result<IncidentResponse>> uploadIncidentPhoto(
    String incidentId, {
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(
      _fakeIncident(
        'mock-trip',
        const ReportIncidentRequest(
          incidentType: IncidentType.other,
          description: 'Photo added.',
        ),
      ),
    );
  }
}

/// [TicketRepository] on a [MockBackend].
class MockTicketRepository implements TicketRepository {
  MockTicketRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  @override
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId) =>
      _authenticated(
        _tokens(),
        latency,
        (token) => _backend.listTicketsForBooking(token, bookingId),
      );

  @override
  Future<Result<List<TicketResponse>>> board(
    String bookingId,
    BoardWithCodeRequest request,
  ) => _authenticated(
    _tokens(),
    latency,
    (token) => _backend.boardWithCode(token, bookingId, request),
  );
}

/// [FleetRepository] on a [MockBackend] (`API_MODE=mock`): the seeded
/// fleet owner is [MockBackend.fleetOwnerPhone].
class MockFleetRepository implements FleetRepository {
  MockFleetRepository(
    this._backend, {
    required this._tokens,
    this.latency = Duration.zero,
  });

  final MockBackend _backend;
  final SessionTokens Function() _tokens;
  final Duration latency;

  /// Signs the call in as the backend does, then runs [body] with the
  /// caller's user id.
  Future<Result<T>> _call<T>(
    Result<T> Function(MockFleetWorld fleets, String userId) body, {
    bool onboarding = false,
  }) => _authenticated(_tokens(), latency, (token) {
    final caller = _backend.fleetCaller(token, onboarding: onboarding);
    return switch (caller) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => body(_backend.fleets, value),
    };
  });

  @override
  Future<Result<FleetOwnerResponse>> registerOwner(
    FleetOwnerRegisterRequest request,
  ) => _call((f, u) => f.registerOwner(u, request), onboarding: true);

  @override
  Future<Result<FleetOwnerResponse>> getOwner() =>
      _call((f, u) => f.getOwner(u));

  @override
  Future<Result<FleetResponse>> createFleet(FleetCreateRequest request) =>
      _call((f, u) => f.createFleet(u, request));

  @override
  Future<Result<List<FleetResponse>>> listFleets() =>
      _call((f, u) => f.listFleets(u));

  @override
  Future<Result<FleetResponse>> getFleet(String fleetId) =>
      _call((f, u) => f.getFleet(u, fleetId));

  @override
  Future<Result<FleetResponse>> updateFleet(
    String fleetId,
    FleetUpdateRequest request,
  ) => _call((f, u) => f.updateFleet(u, fleetId, request));

  @override
  Future<Result<FleetSummaryResponse>> fleetAnalytics(String fleetId) =>
      _call((f, u) => f.analytics(u, fleetId));

  @override
  Future<Result<List<LiveTripResponse>>> liveTrips(String fleetId) =>
      _call((f, u) => f.liveTrips(u, fleetId));

  @override
  Future<Result<List<FleetDriverResponse>>> fleetDrivers(String fleetId) =>
      _call((f, u) => f.fleetDrivers(u, fleetId));

  @override
  Future<Result<DriverLookupResponse>> lookupDriver(String phone) =>
      _call((f, u) => f.lookupDriver(phone));

  @override
  Future<Result<VehicleResponse>> createVehicle(
    String fleetId,
    VehicleCreateRequest request,
  ) => _call((f, u) => f.createVehicle(u, fleetId, request));

  @override
  Future<Result<List<VehicleResponse>>> listVehicles(String fleetId) =>
      _call((f, u) => f.listVehicles(u, fleetId));

  @override
  Future<Result<VehicleResponse>> getVehicle(String vehicleId) =>
      _call((f, u) => f.getVehicle(u, vehicleId));

  @override
  Future<Result<VehicleResponse>> updateVehicle(
    String vehicleId,
    VehicleUpdateRequest request,
  ) => _call((f, u) => f.updateVehicle(u, vehicleId, request));

  @override
  Future<Result<List<VehicleDocumentResponse>>> listVehicleDocuments(
    String vehicleId,
  ) => _call((f, u) => f.listDocuments(u, vehicleId));

  @override
  Future<Result<VehicleDocumentResponse>> uploadVehicleDocument(
    String vehicleId, {
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
  }) => _call(
    (f, u) => f.uploadDocument(
      u,
      vehicleId,
      documentType: documentType,
      size: bytes.length,
      filename: filename,
      contentType: contentType,
      expiryDate: expiryDate,
    ),
  );

  @override
  Future<Result<DocumentDownloadUrlResponse>> vehicleDocumentDownloadUrl(
    String vehicleId,
    String documentId,
  ) => _call((f, u) => f.downloadUrl(u, vehicleId, documentId));

  @override
  Future<Result<SeatLayoutResponse>> getSeatLayout(String vehicleId) =>
      _call((f, u) => f.getLayout(u, vehicleId));

  @override
  Future<Result<SeatLayoutResponse>> setSeatLayout(
    String vehicleId,
    SeatLayoutRequest request,
  ) => _call((f, u) => f.setLayout(u, vehicleId, request));

  @override
  Future<Result<void>> assignDriver(String vehicleId, String driverId) =>
      _call((f, u) => f.assignDriver(u, vehicleId, driverId));

  @override
  Future<Result<void>> unassignDriver(String vehicleId, String driverId) =>
      _call((f, u) => f.unassignDriver(u, vehicleId, driverId));
}
