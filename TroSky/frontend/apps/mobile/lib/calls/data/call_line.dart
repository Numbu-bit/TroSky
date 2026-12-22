import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// News of a call on `/ws/calls`.
typedef CallNews = ({String callId, CallStatus status});

/// The backend's line to this phone about calls, open between [open] and
/// [close] and reopened when it drops.
abstract interface class CallLine {
  Stream<CallNews> get news;

  /// The line is up, again too: news may have been missed before this.
  Stream<void> get opened;

  void open();
  void close();
  void dispose();
}

class SocketCallLine implements CallLine {
  SocketCallLine({
    required this.baseUrl,
    required this.ticket,
    WebSocketChannel Function(Uri uri)? openSocket,
    this.connectTimeout = const Duration(seconds: 10),
    this.steadyAfter = const Duration(seconds: 30),
    Random? random,
  }) : _openSocket = openSocket ?? WebSocketChannel.connect,
       _random = random ?? Random();

  /// Like `wss://host/api/v1`.
  final String baseUrl;

  /// A one-time ticket for the next connection, or null when there is none
  /// to be had (offline, signed out, rate limited).
  final Future<String?> Function() ticket;
  final WebSocketChannel Function(Uri uri) _openSocket;
  final Duration connectTimeout;

  /// How long a connection must last to count as a good one. Without it, a
  /// server that accepts and then closes would be asked again every second.
  final Duration steadyAfter;
  final Random _random;

  final StreamController<CallNews> _news = StreamController.broadcast();
  final StreamController<void> _opened = StreamController.broadcast();
  bool _wanted = false;

  /// Counts connections, so one overtaken by [close] lets go of its socket.
  int _attempt = 0;
  int _failures = 0;
  WebSocketChannel? _socket;
  StreamSubscription<Object?>? _frames;
  Timer? _retry;
  Timer? _steady;

  @override
  Stream<CallNews> get news => _news.stream;

  @override
  Stream<void> get opened => _opened.stream;

  @override
  void open() {
    if (_wanted || _news.isClosed) return;
    _wanted = true;
    _failures = 0;
    unawaited(_connect());
  }

  @override
  void close() {
    _wanted = false;
    _attempt++;
    _letGo();
  }

  @override
  void dispose() {
    close();
    _news.close();
    _opened.close();
  }

  void _letGo() {
    _retry?.cancel();
    _steady?.cancel();
    unawaited(_frames?.cancel());
    _frames = null;
    unawaited(_socket?.sink.close());
    _socket = null;
  }

  Future<void> _connect() async {
    final attempt = ++_attempt;
    final ticket = await this.ticket();
    if (attempt != _attempt) return;
    if (ticket == null || ticket.isEmpty) return _again();
    WebSocketChannel? socket;
    try {
      socket = _openSocket(
        Uri.parse(
          '$baseUrl/ws/calls',
        ).replace(queryParameters: {'ticket': ticket}),
      );
      await socket.ready.timeout(connectTimeout);
      if (attempt != _attempt) {
        unawaited(socket.sink.close());
        return;
      }
      _socket = socket;
      _frames = socket.stream.listen(
        _read,
        onError: (_) => _dropped(attempt),
        onDone: () => _dropped(attempt),
        cancelOnError: true,
      );
      _steady = Timer(steadyAfter, () => _failures = 0);
      _opened.add(null);
    } on Object catch (error) {
      unawaited(socket?.sink.close());
      if (attempt != _attempt) return;
      // Its type only: the message can quote the URL, ticket included.
      developer.log(
        'call_line_failed',
        name: 'trosky.calls',
        error: error.runtimeType.toString(),
      );
      _again();
    }
  }

  void _dropped(int attempt) {
    if (attempt != _attempt) return;
    _letGo();
    _again();
  }

  /// 1, 2, 4 … 60 s, plus up to a second so phones don't return together.
  void _again() {
    if (!_wanted) return;
    final seconds = min(1 << min(_failures++, 6), 60);
    _retry?.cancel();
    _retry = Timer(
      Duration(seconds: seconds, milliseconds: _random.nextInt(1000)),
      () => unawaited(_connect()),
    );
  }

  void _read(Object? frame) {
    if (frame is! String) return;
    try {
      final json = jsonObject(jsonDecode(frame));
      _news.add((
        callId: json['call_id'] as String,
        status: CallStatus.parse(json['status']),
      ));
    } on Object catch (error) {
      developer.log(
        'call_news_unreadable',
        name: 'trosky.calls',
        error: error.runtimeType.toString(),
      );
    }
  }
}

/// Mock mode: nobody else is there to call.
class QuietCallLine implements CallLine {
  const QuietCallLine();

  @override
  Stream<CallNews> get news => const Stream.empty();

  @override
  Stream<void> get opened => const Stream.empty();

  @override
  void open() {}

  @override
  void close() {}

  @override
  void dispose() {}
}

final callLineProvider = Provider<CallLine>((ref) {
  final env = ref.watch(envProvider);
  if (env.apiMode == ApiMode.mock) return const QuietCallLine();
  final line = SocketCallLine(
    baseUrl: env.wsBaseUrl,
    ticket: () async =>
        (await ref.read(callRepositoryProvider).webSocketTicket()).valueOrNull,
  );
  ref.onDispose(line.dispose);
  return line;
});
