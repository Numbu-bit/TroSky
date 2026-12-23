import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/booking_dto.dart';
import '../dto/favourite_place_dto.dart';
import '../dto/paginated.dart';
import '../dto/safety_dto.dart';

/// `/bookings` (backend/app/api/v1/bookings.py).
abstract interface class BookingRepository {
  /// Holds the seats. With booking acceptance on (the backend's default)
  /// the booking is `awaiting_acceptance` until the driver answers, by
  /// `expires_at` (`BOOKING_ACCEPT_TIMEOUT_SECONDS`, 120 s); accepted, it is
  /// `pending` for `SEAT_RESERVATION_HOLD_SECONDS` (600 s) to pay. With it
  /// off, it is `pending` straight away. Unanswered or declined, it moves to
  /// another vehicle (a new `trip_id`, still `awaiting_acceptance`) or ends
  /// (`expired` or `cancelled`). [idempotencyKey] makes a retry of the same
  /// request return the same booking instead of a second one.
  ///
  /// 409 `SEAT_NOT_AVAILABLE` (`details.seat_id`), 409 `TRIP_NOT_BOOKABLE`,
  /// 403 `ACCOUNT_NOT_VERIFIED`, 422 `STOP_NOT_ON_ROUTE` / validation.
  Future<Result<BookingResponse>> create(
    BookingCreateRequest request, {
    required String idempotencyKey,
  });

  /// The signed-in passenger's bookings, newest first; [statuses] and
  /// [upcoming] narrow them (backend gap G12).
  Future<Result<Paginated<BookingResponse>>> list({
    List<BookingStatus>? statuses,
    bool? upcoming,
    int limit = 20,
    int offset = 0,
  });

  /// The Trip History card (G25): paid trips departing in [month]
  /// ("2026-10"; the backend's default is this month), what they cost and
  /// what sharing saved.
  Future<Result<BookingSummaryResponse>> summary({String? month});

  Future<Result<BookingResponse>> get(String bookingId);

  /// Before the trip starts, or while the driver hasn't answered, this is
  /// decided at once: the seats are released and the booking is
  /// `cancelled`, or `refund_pending` when it was paid (an admin then
  /// approves the refund, back the way it was paid). Once the trip has
  /// started, the request waits for an admin and the booking comes back
  /// unchanged. 409 `INVALID_STATE_TRANSITION` when it already ended.
  ///
  /// `reason` is serialised as the enum's snake_case name (G37); the
  /// backend accepts it on the existing `reason` string field.
  // TODO(G37): also send `reason_note` for `other` once the backend
  // accepts it (today the request model is extra="forbid", so an unknown
  // field would 422).
  Future<Result<BookingResponse>> cancel(
    String bookingId, {
    CancelReason? reason,
  });

  /// `POST /bookings/{booking_id}/rating` — rate a completed trip.
  /// 409 if already rated (ratings are not editable).
  Future<Result<RatingResponse>> rate(
    String bookingId,
    RateBookingRequest request,
  );

  /// `GET /bookings/{booking_id}/rating` — null when the passenger hasn't
  /// rated yet. 404 at the HTTP layer surfaces as `NotFoundFailure`.
  Future<Result<RatingResponse>> getRating(String bookingId);

  /// `POST /bookings/{booking_id}/share` — mint a public share link
  /// (12 h TTL). Returns `{url, token, expires_at}`. The backend
  /// enforces that only the booking's passenger may mint; a paid
  /// booking is required. Live tracking opens the URL in a browser.
  Future<Result<TripShareLinkResponse>> mintShareLink(String bookingId);

  /// `DELETE /bookings/{booking_id}/share` — revoke every active
  /// share link for this booking. Later calls to those URLs answer
  /// 410 `reason: stopped`.
  Future<Result<void>> revokeShareLinks(String bookingId);

  /// `GET /bookings/{booking_id}/receipt`: the numbered receipt, a PDF.
  /// 409 `BOOKING_NOT_PAID` when nothing was paid.
  Future<Result<Uint8List>> receipt(String bookingId);
}

/// [BookingRepository] against the backend.
class LiveBookingRepository implements BookingRepository {
  LiveBookingRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<BookingResponse>> create(
    BookingCreateRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/bookings',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => BookingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<Paginated<BookingResponse>>> list({
    List<BookingStatus>? statuses,
    bool? upcoming,
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/bookings',
      queryParameters: {
        if (statuses != null && statuses.isNotEmpty)
          'status': statuses.map(bookingStatusName).join(','),
        'upcoming': ?upcoming,
        'limit': limit,
        'offset': offset,
      },
    ),
    (data) => Paginated.fromJson(jsonObject(data), BookingResponse.fromJson),
  );

  @override
  Future<Result<BookingSummaryResponse>> summary({String? month}) => apiCall(
    () => _dio.get<Object?>(
      '/bookings/summary',
      queryParameters: {'month': ?month},
    ),
    (data) => BookingSummaryResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<BookingResponse>> get(String bookingId) => apiCall(
    () => _dio.get<Object?>('/bookings/$bookingId'),
    (data) => BookingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<BookingResponse>> cancel(
    String bookingId, {
    CancelReason? reason,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/bookings/$bookingId/cancel',
      data: {if (reason != null) 'reason': cancelReasonName(reason)},
    ),
    (data) => BookingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<RatingResponse>> rate(
    String bookingId,
    RateBookingRequest request,
  ) => apiCall(
    () => _dio.post<Object?>(
      '/bookings/$bookingId/rating',
      data: request.toJson(),
    ),
    (data) => RatingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<RatingResponse>> getRating(String bookingId) => apiCall(
    () => _dio.get<Object?>('/bookings/$bookingId/rating'),
    (data) => RatingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<TripShareLinkResponse>> mintShareLink(String bookingId) =>
      apiCall(
        () => _dio.post<Object?>('/bookings/$bookingId/share', data: const {}),
        (data) => TripShareLinkResponse.fromJson(jsonObject(data)),
      );

  @override
  Future<Result<void>> revokeShareLinks(String bookingId) =>
      apiCall(() => _dio.delete<Object?>('/bookings/$bookingId/share'), (_) {});

  @override
  Future<Result<Uint8List>> receipt(String bookingId) => apiCall(
    () => _dio.get<Object?>(
      '/bookings/$bookingId/receipt',
      options: Options(responseType: ResponseType.bytes),
    ),
    (data) {
      final bytes = Uint8List.fromList(data! as List<int>);
      // A captive portal answers 200 with a web page: that is no receipt.
      if (!_isPdf(bytes)) throw const FormatException('Not a PDF.');
      return bytes;
    },
  );
}

bool _isPdf(Uint8List bytes) =>
    bytes.length > 4 && String.fromCharCodes(bytes, 0, 5) == '%PDF-';

/// The backend's string for [reason] ("change_of_plans"), matching the
/// snake_case `@JsonEnum` serialisation on [CancelReason].
String cancelReasonName(CancelReason reason) => _snake(reason.name);

/// The backend's name for [status] ("payment_pending").
String bookingStatusName(BookingStatus status) => _snake(status.name);

String _snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
