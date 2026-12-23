import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/call_dto.dart';

/// Calls between a passenger and their driver through the app, so neither
/// sees the other's number (backend/app/api/v1/calls.py).
abstract interface class CallRepository {
  /// `POST /calls`: rings the other person on [bookingId]. Codes to expect:
  /// `CALLS_UNAVAILABLE`, `CALLS_CLOSED`, `CALLEE_BUSY`, `CALL_INCOMING`.
  Future<Result<CallJoinResponse>> start(String bookingId);

  /// `POST /calls/{id}/answer`. `CALL_OVER` when it has stopped ringing.
  Future<Result<CallJoinResponse>> answer(String callId);

  /// `POST /calls/{id}/end`: hangs up, declines or stops ringing. Ending a
  /// call that is over does nothing.
  Future<Result<CallResponse>> end(String callId);

  /// `GET /calls/{id}`.
  Future<Result<CallResponse>> call(String callId);

  /// `GET /calls/current`.
  Future<Result<CurrentCallResponse>> current();

  /// `POST /auth/ws/ticket`: opens one `/ws/calls` socket, once, within
  /// 60 s. Never log it.
  Future<Result<String>> webSocketTicket();
}

/// [CallRepository] against the backend.
class LiveCallRepository implements CallRepository {
  LiveCallRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<CallJoinResponse>> start(String bookingId) => apiCall(
    () => _dio.post<Object?>('/calls', data: {'booking_id': bookingId}),
    (data) => CallJoinResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<CallJoinResponse>> answer(String callId) => apiCall(
    () => _dio.post<Object?>('/calls/$callId/answer'),
    (data) => CallJoinResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<CallResponse>> end(String callId) => apiCall(
    () => _dio.post<Object?>('/calls/$callId/end'),
    (data) => CallResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<CallResponse>> call(String callId) => apiCall(
    () => _dio.get<Object?>('/calls/$callId'),
    (data) => CallResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<CurrentCallResponse>> current() => apiCall(
    () => _dio.get<Object?>('/calls/current'),
    (data) => CurrentCallResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<String>> webSocketTicket() => apiCall(
    () => _dio.post<Object?>('/auth/ws/ticket'),
    (data) => jsonObject(data)['ticket']! as String,
  );
}

/// [CallRepository] for `API_MODE=mock`: whoever is called picks up after
/// [answersAfter], so the whole call can be seen without a second phone.
class MockCallRepository implements CallRepository {
  MockCallRepository({
    this.latency = Duration.zero,
    this.answersAfter = const Duration(seconds: 4),
    this.callingAsDriver = _never,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static bool _never() => false;

  final Duration latency;
  final Duration answersAfter;

  /// Whether the person using the app is a driver now.
  final bool Function() callingAsDriver;
  final DateTime Function() _clock;

  CallResponse? _call;
  int _count = 0;

  CallResponse _with(CallResponse call, CallStatus status, {DateTime? at}) =>
      CallResponse(
        id: call.id,
        bookingId: call.bookingId,
        status: status,
        incoming: call.incoming,
        withDriver: call.withDriver,
        otherPartyName: call.otherPartyName,
        createdAt: call.createdAt,
        expiresAt: at?.add(const Duration(minutes: 10)) ?? call.expiresAt,
        answeredAt: at ?? call.answeredAt,
      );

  Future<void> _wait() =>
      latency > Duration.zero ? Future<void>.delayed(latency) : Future.value();

  @override
  Future<Result<CallJoinResponse>> start(String bookingId) async {
    await _wait();
    final now = _clock();
    final call = _call = CallResponse(
      id: 'c0000000-0000-4000-8000-${'${++_count}'.padLeft(12, '0')}',
      bookingId: bookingId,
      status: CallStatus.ringing,
      incoming: false,
      withDriver: !callingAsDriver(),
      createdAt: now,
      expiresAt: now.add(const Duration(seconds: 45)),
    );
    return Ok(CallJoinResponse(call: call, url: 'mock', token: 'mock'));
  }

  @override
  Future<Result<CallJoinResponse>> answer(String callId) async => const Err(
    ConflictFailure(
      code: 'CALL_OVER',
      message: 'This call is over.',
      statusCode: 409,
    ),
  );

  @override
  Future<Result<CallResponse>> end(String callId) async {
    final result = await call(callId);
    if (result case Ok(:final value) when value.status.live) {
      return Ok(_call = _with(value, CallStatus.ended));
    }
    return result;
  }

  @override
  Future<Result<CallResponse>> call(String callId) async {
    await _wait();
    final call = _call;
    if (call == null || call.id != callId) {
      return const Err(
        NotFoundFailure(
          code: 'NOT_FOUND',
          message: 'Call not found.',
          statusCode: 404,
        ),
      );
    }
    final now = _clock();
    if (call.status == CallStatus.ringing &&
        now.difference(call.createdAt) >= answersAfter) {
      return Ok(_call = _with(call, CallStatus.answered, at: now));
    }
    return Ok(call);
  }

  @override
  Future<Result<CurrentCallResponse>> current() async =>
      const Ok(CurrentCallResponse(call: null, canBeCalled: false));

  @override
  Future<Result<String>> webSocketTicket() async => const Err(
    UnknownFailure(
      code: 'NOT_IMPLEMENTED',
      message: 'Mock mode has no live calls.',
    ),
  );
}
