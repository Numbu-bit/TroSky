import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../data/safety_outbox.dart';

final safetyOutboxProvider = Provider<SafetyOutbox>(
  (ref) => SafetyOutbox(
    account: () => switch (ref.read(sessionControllerProvider).value) {
      SessionAuthenticated(:final user) => user.id,
      _ => null,
    },
  ),
);

/// How often an SOS, or "I'm safe now", that couldn't be sent is tried
/// again while the app is open.
const Duration sosRetryEvery = Duration(seconds: 30);

/// Tries the safety outbox again every [sosRetryEvery] once [start]ed,
/// until no alert waits in it. The app itself only does so when it starts,
/// comes to the front or signs in, and someone waiting for signal does none
/// of those.
class SosRetry {
  SosRetry(this._ref);
  final Ref _ref;
  Timer? _timer;

  void start() =>
      _timer ??= Timer.periodic(sosRetryEvery, (_) => unawaited(_tick()));

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    final outbox = _ref.read(safetyOutboxProvider);
    try {
      await outbox.replay(_ref.read(safetyRepositoryProvider), timed: true);
      if ((await outbox.pending(sos: true)).isEmpty) stop();
    } on Object {
      // Storage unavailable: the next tick tries again.
    }
  }
}

final sosRetryProvider = Provider<SosRetry>((ref) {
  final retry = SosRetry(ref);
  ref.onDispose(retry.stop);
  return retry;
});
