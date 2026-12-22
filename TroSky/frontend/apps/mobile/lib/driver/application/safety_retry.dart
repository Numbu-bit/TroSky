import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../../passenger/safety/application/safety_providers.dart';
import 'driver_providers.dart';

/// How often a driver's unsent SOS or incident report is tried again.
const Duration safetyRetryEvery = Duration(seconds: 30);

/// Sends what the safety outbox holds every [safetyRetryEvery] while a
/// driver is signed in. The app itself only does so when it starts, comes
/// to the front or signs in; a driver in a dead zone keeps the app open (or
/// Google Maps in front), so none of those happens when the signal is back.
/// With nothing waiting it only looks at the phone's storage. A report or
/// photo that keeps failing is tried less often; an SOS every time.
final driverSafetyRetryProvider = Provider.autoDispose<void>((ref) {
  if (ref.watch(driverAccountProvider) == null) return;
  final timer = Timer.periodic(
    safetyRetryEvery,
    (_) => unawaited(
      ref
          .read(safetyOutboxProvider)
          .replay(ref.read(safetyRepositoryProvider), timed: true)
          // It never throws by itself; the next tick tries again.
          .catchError((Object _) {}),
    ),
  );
  ref.onDispose(timer.cancel);
});
