// The live tracking pipe: one-time tickets, the first position, silence,
// and pausing, with a fake socket and fake time.

import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/tracking/data/trip_tracking_service.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Sink implements WebSocketSink {
  bool closed = false;
  @override
  Future<void> close([int? closeCode, String? closeReason]) async =>
      closed = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Socket implements WebSocketChannel {
  _Socket(this.uri, {Future<void>? ready}) : ready = ready ?? Future.value();
  final Uri uri;
  final incoming = StreamController<dynamic>();
  @override
  final Future<void> ready;
  @override
  final _Sink sink = _Sink();
  @override
  Stream<dynamic> get stream => incoming.stream;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tracking implements TrackingRepository {
  int polls = 0;
  DateTime at = DateTime.utc(2026, 12, 22, 8);
  AppFailure? failure;
  @override
  Future<Result<LiveLocationResponse>> tripLocation(String tripId) async {
    polls++;
    if (failure case final failure?) return Err(failure);
    return Ok(
      LiveLocationResponse(
        tripId: tripId,
        latitude: 5.6,
        longitude: -0.19,
        recordedAt: at,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final env = Env.parse(
    apiBaseUrl: 'https://api.test/api/v1',
    wsBaseUrl: 'wss://api.test/api/v1',
    apiMode: 'live',
    deployEnv: 'staging',
  );

  late _Tracking repo;
  late List<_Socket> sockets;
  late List<TripTrackingUpdate> updates;
  late List<Object> failures;
  var tickets = 0;
  String? Function() nextTicket = () => null;

  LiveTripTrackingService start({Future<void>? ready}) {
    final service = LiveTripTrackingService(
      env: env,
      repository: repo,
      socketTicket: () async => nextTicket(),
      openSocket: (uri) {
        final socket = _Socket(uri, ready: ready);
        sockets.add(socket);
        return socket;
      },
    );
    service.start('t1').listen(updates.add, onError: failures.add);
    return service;
  }

  String frame(DateTime at) => jsonEncode({
    'trip_id': 't1',
    'latitude': 5.61,
    'longitude': -0.18,
    'recorded_at': at.toIso8601String(),
  });

  setUp(() {
    repo = _Tracking();
    sockets = [];
    updates = [];
    failures = [];
    tickets = 0;
    nextTicket = () => 'one-time-${++tickets}';
  });

  test('opens with a one-time ticket, never the access token', () {
    fakeAsync((async) {
      final service = start();
      async.flushMicrotasks();
      expect(
        sockets.single.uri.toString(),
        'wss://api.test/api/v1/ws/trips/t1/track?ticket=one-time-1',
      );
      service.dispose();
    });
  });

  test('every connection takes a new ticket', () {
    fakeAsync((async) {
      final service = start();
      async.flushMicrotasks();
      unawaited(sockets.single.incoming.close());
      async.elapse(const Duration(seconds: 2));
      expect(sockets.last.uri.queryParameters['ticket'], 'one-time-2');
      service.dispose();
    });
  });

  test('asks for the last position as soon as it connects', () {
    fakeAsync((async) {
      final service = start();
      async.flushMicrotasks();
      expect(repo.polls, 1);
      expect(updates.single.source, TripTrackingSource.webSocket);
      service.dispose();
    });
  });

  test('a silent socket is backed by a poll every 20 s; a frame resets it', () {
    fakeAsync((async) {
      final service = start();
      async.elapse(const Duration(seconds: 15));
      sockets.single.incoming.add(frame(DateTime.utc(2026, 12, 22, 8, 1)));
      async.elapse(const Duration(seconds: 15));
      expect(repo.polls, 1);
      async.elapse(const Duration(seconds: 6));
      expect(repo.polls, 2);
      service.dispose();
    });
  });

  test('a late answer never moves the bus back in time', () {
    fakeAsync((async) {
      final service = start();
      async.flushMicrotasks();
      sockets.single.incoming.add(frame(DateTime.utc(2026, 12, 22, 8, 5)));
      async.elapse(const Duration(seconds: 21));
      expect(repo.polls, 2);
      expect(updates, hasLength(2));
      expect(updates.last.location.recordedAt.minute, 5);
      service.dispose();
    });
  });

  test('without a ticket it polls, and keeps trying for a socket', () {
    fakeAsync((async) {
      nextTicket = () => null;
      final service = start();
      async.flushMicrotasks();
      expect(sockets, isEmpty);
      expect(updates.single.source, TripTrackingSource.pollFallback);
      nextTicket = () => 'back';
      async.elapse(const Duration(seconds: 3));
      expect(sockets, hasLength(1));
      service.dispose();
    });
  });

  test('a socket that connects after the timeout is closed', () {
    fakeAsync((async) {
      final ready = Completer<void>();
      final service = start(ready: ready.future);
      async.elapse(const Duration(seconds: 6));
      expect(sockets.first.sink.closed, isTrue);
      expect(updates.last.source, TripTrackingSource.pollFallback);
      service.dispose();
    });
  });

  test('says why a poll brought no position', () {
    fakeAsync((async) {
      nextTicket = () => null;
      repo.failure = const NotFoundFailure(code: 'NOT_FOUND', message: '');
      final service = start();
      async.flushMicrotasks();
      expect(failures.single, isA<NotFoundFailure>());
      repo.failure = const NetworkFailure(code: 'NETWORK_ERROR', message: '');
      async.elapse(const Duration(seconds: 6));
      expect(failures.last, isA<NetworkFailure>());
      expect(updates, isEmpty);
      service.dispose();
    });
  });

  test('a pause while connecting closes that socket', () {
    fakeAsync((async) {
      final ready = Completer<void>();
      final service = start(ready: ready.future);
      async.flushMicrotasks();
      service.pause();
      ready.complete();
      async.flushMicrotasks();
      expect(sockets.single.sink.closed, isTrue);
      async.elapse(const Duration(minutes: 2));
      expect(repo.polls, 0);
      service.resume();
      async.flushMicrotasks();
      expect(sockets, hasLength(2));
      service.dispose();
    });
  });
}
