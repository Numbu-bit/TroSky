import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/calls/data/call_line.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Socket implements WebSocketChannel {
  _Socket({this.refused = false});

  final bool refused;
  final StreamController<Object?> server = StreamController();
  bool closed = false;

  @override
  Future<void> get ready =>
      refused ? Future.error(StateError('ticket=secret')) : Future.value();

  @override
  Stream<Object?> get stream => server.stream;

  @override
  WebSocketSink get sink => _Sink(() => closed = true);

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

class _Sink implements WebSocketSink {
  _Sink(this._onClose);

  final void Function() _onClose;

  @override
  Future<void> close([int? closeCode, String? closeReason]) async => _onClose();

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

void main() {
  late List<Uri> opened;
  late List<_Socket> sockets;
  late int tickets;

  SocketCallLine line({bool refused = false, bool noTicket = false}) {
    opened = [];
    sockets = [];
    tickets = 0;
    return SocketCallLine(
      baseUrl: 'wss://api.example/api/v1',
      ticket: () async => noTicket ? null : 'ticket-${++tickets}',
      openSocket: (uri) {
        opened.add(uri);
        final socket = _Socket(refused: refused);
        sockets.add(socket);
        return socket;
      },
    );
  }

  test('opens with a fresh ticket and passes the news on', () {
    fakeAsync((async) {
      final calls = line();
      final news = <CallNews>[];
      calls.news.listen(news.add);
      calls.open();
      async.flushMicrotasks();
      expect(
        opened.single.toString(),
        'wss://api.example/api/v1/ws/calls?ticket=ticket-1',
      );

      sockets.single.server
        ..add('{"call_id":"c1","status":"ringing"}')
        ..add('not json')
        ..add('{"status":"ringing"}')
        ..add('{"call_id":"c1","status":"something new"}');
      async.flushMicrotasks();
      expect(news, [
        (callId: 'c1', status: CallStatus.ringing),
        (callId: 'c1', status: CallStatus.ended),
      ]);
      calls.dispose();
    });
  });

  test('comes back with a new ticket when it drops, slower each time', () {
    fakeAsync((async) {
      final calls = line();
      var up = 0;
      calls.opened.listen((_) => up++);
      calls.open();
      async.flushMicrotasks();
      sockets.last.server.close();
      async.elapse(const Duration(seconds: 2));
      expect(opened.last.queryParameters['ticket'], 'ticket-2');
      expect(up, 2);

      // Accepted and dropped at once, again and again.
      for (var i = 0; i < 8; i++) {
        sockets.last.server.close();
        async.elapse(const Duration(seconds: 62));
      }
      final before = opened.length;
      sockets.last.server.close();
      async.elapse(const Duration(seconds: 2));
      expect(opened.length, before + 1, reason: 'a minute up counts as good');
      calls.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('a server that refuses is not asked more than once a minute', () {
    fakeAsync((async) {
      final calls = line(refused: true)..open();
      async.elapse(const Duration(minutes: 10));
      expect(opened.length, inInclusiveRange(8, 18));
      calls.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('no ticket: tries later, without a socket', () {
    fakeAsync((async) {
      final calls = line(noTicket: true)..open();
      async.elapse(const Duration(seconds: 30));
      expect(opened, isEmpty);
      calls.dispose();
    });
  });

  test('closed while connecting: the socket is let go', () {
    fakeAsync((async) {
      final calls = line()..open();
      calls.close();
      async.flushMicrotasks();
      expect(opened, isEmpty);

      calls.open();
      async.flushMicrotasks();
      calls.close();
      async.elapse(const Duration(minutes: 2));
      expect(sockets.single.closed, isTrue);
      expect(opened.length, 1);
      calls.dispose();
    });
  });
}
