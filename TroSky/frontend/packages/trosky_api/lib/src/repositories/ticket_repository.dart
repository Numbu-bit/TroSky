import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/ticket_dto.dart';

/// `/bookings/{id}/tickets` and `/tickets/{id}` (backend/app/api/v1/
/// tickets.py). Tickets are issued by the backend when a booking moves
/// to `confirmed`; the list is empty until then.
abstract interface class TicketRepository {
  /// Every ticket issued for [bookingId] (one per booked seat). Empty
  /// list until the booking is confirmed.
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId);

  /// Boards with the code on the driver's phone: every unused ticket on
  /// this paid booking is used at once. 400 `BOARDING_CODE_INVALID` (or
  /// `WRONG_VEHICLE`) for a forged, expired or other vehicle's code, 422
  /// `TOO_FAR_FROM_VEHICLE`, 409 when unpaid or already boarded, 404 for
  /// someone else's booking.
  Future<Result<List<TicketResponse>>> board(
    String bookingId,
    BoardWithCodeRequest request,
  );
}

/// [TicketRepository] against the backend.
class LiveTicketRepository implements TicketRepository {
  LiveTicketRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId) =>
      apiCall(
        () => _dio.get<Object?>('/bookings/$bookingId/tickets'),
        (data) => (data as List)
            .cast<Map<String, dynamic>>()
            .map(TicketResponse.fromJson)
            .toList(),
      );

  @override
  Future<Result<List<TicketResponse>>> board(
    String bookingId,
    BoardWithCodeRequest request,
  ) {
    if (!_uuid.hasMatch(bookingId)) {
      throw ArgumentError.value(bookingId, 'bookingId', 'not a UUID');
    }
    return apiCall(
      () => _dio.post<Object?>(
        '/bookings/$bookingId/board',
        data: request.toJson(),
      ),
      (data) => (data! as List)
          .cast<Map<String, dynamic>>()
          .map(TicketResponse.fromJson)
          .toList(),
    );
  }
}

final RegExp _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
