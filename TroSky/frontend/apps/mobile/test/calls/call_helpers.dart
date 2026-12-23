import 'dart:async';

import 'package:mobile/app/telemetry.dart';
import 'package:mobile/calls/data/call_device.dart';
import 'package:mobile/calls/data/call_engine.dart';
import 'package:mobile/calls/data/call_line.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

const bookingId = 'b1';
final callStart = DateTime.utc(2026, 12, 22, 8);

CallResponse aCall({
  String id = 'c1',
  CallStatus status = CallStatus.ringing,
  bool incoming = false,
  bool withDriver = true,
  String? name = 'Kofi',
}) => CallResponse(
  id: id,
  bookingId: bookingId,
  status: status,
  incoming: incoming,
  withDriver: withDriver,
  otherPartyName: name,
  createdAt: callStart,
  expiresAt: status == CallStatus.answered
      ? callStart.add(const Duration(seconds: 5, minutes: 10))
      : callStart.add(const Duration(seconds: 45)),
  answeredAt: status == CallStatus.answered
      ? callStart.add(const Duration(seconds: 5))
      : null,
);

AppFailure refused(String code) =>
    ConflictFailure(code: code, message: code, statusCode: 409);

/// The backend's side of calls, set by hand.
class FakeCalls implements CallRepository {
  /// What `GET /calls/{id}` says.
  CallResponse now = aCall();
  CallResponse? currentCall;
  bool canBeCalled = true;
  AppFailure? startFailure;
  AppFailure? answerFailure;
  AppFailure? endFailure;

  /// Holds `POST /calls` until completed.
  Completer<void>? slowStart;
  final List<String> asked = [];

  CallJoinResponse get _join =>
      CallJoinResponse(call: now, url: 'wss://calls', token: 'secret');

  @override
  Future<Result<CallJoinResponse>> start(String bookingId) async {
    asked.add('start $bookingId');
    await slowStart?.future;
    if (startFailure case final failure?) return Err(failure);
    return Ok(_join);
  }

  @override
  Future<Result<CallJoinResponse>> answer(String callId) async {
    asked.add('answer $callId');
    if (answerFailure case final failure?) return Err(failure);
    now = aCall(
      id: callId,
      status: CallStatus.answered,
      incoming: true,
      withDriver: now.withDriver,
    );
    return Ok(_join);
  }

  @override
  Future<Result<CallResponse>> end(String callId) async {
    asked.add('end $callId');
    if (endFailure case final failure?) return Err(failure);
    return Ok(now);
  }

  @override
  Future<Result<CallResponse>> call(String callId) async => Ok(now);

  @override
  Future<Result<CurrentCallResponse>> current() async {
    asked.add('current');
    return Ok(CurrentCallResponse(call: currentCall, canBeCalled: canBeCalled));
  }

  @override
  Future<Result<String>> webSocketTicket() async => const Ok('ticket');
}

class FakeEngine implements CallEngine {
  FakeEngine({this.microphone = true, this.canJoin = true});

  final bool microphone;
  final bool canJoin;
  final StreamController<CallSoundEvent> sound = StreamController.broadcast();
  String? joined;
  bool muted = false;
  bool speaker = false;
  bool left = false;

  @override
  Stream<CallSoundEvent> get events => sound.stream;

  @override
  Future<bool> openMicrophone() async => microphone;

  @override
  Future<void> join({required String url, required String token}) async {
    if (!canJoin) throw StateError('no route');
    joined = url;
  }

  @override
  Future<void> setMuted(bool muted) async => this.muted = muted;

  @override
  Future<void> setSpeaker(bool on) async => speaker = on;

  @override
  Future<void> leave() async => left = true;
}

class FakeDevice implements CallDevice {
  bool busy = false;
  bool atEar = false;

  @override
  Future<void> begin({required String title, required String text}) async =>
      busy = true;

  @override
  Future<void> setAtEar(bool on) async => atEar = on;

  @override
  Future<void> end() async {
    busy = false;
    atEar = false;
  }
}

class FakeLine implements CallLine {
  final StreamController<CallNews> _news = StreamController.broadcast();
  final StreamController<void> _opened = StreamController.broadcast();
  bool isOpen = false;

  void say(CallStatus status, {String callId = 'c1'}) =>
      _news.add((callId: callId, status: status));

  void connected() => _opened.add(null);

  @override
  Stream<CallNews> get news => _news.stream;

  @override
  Stream<void> get opened => _opened.stream;

  @override
  void open() => isOpen = true;

  @override
  void close() => isOpen = false;

  @override
  void dispose() {}
}

class CallTelemetry implements TelemetryService {
  final List<TelemetryEvent> events = [];

  @override
  void emit(TelemetryEvent event) => events.add(event);

  Map<String, Object?>? last(String name) =>
      events.where((e) => e.name == name).lastOrNull?.params;
}
