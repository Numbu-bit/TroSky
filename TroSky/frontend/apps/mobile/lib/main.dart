import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import 'app/crash_reporting.dart';
import 'app/crash_screen.dart';
import 'app/push/push_service.dart';
import 'app/trosky_mobile_app.dart';
import 'passenger/search/domain/known_place.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A widget that fails to build shows "Something went wrong" instead of a
  // grey box (release builds), and errors go to crash reporting when the
  // build has a SENTRY_DSN.
  installCrashScreen();
  registerKnownPlacesCredit();
  await runWithCrashReporting(appRunner: _start);
}

/// Each start gets its own [CrashBoundary], so a second failed start counts
/// as one.
var _attempt = 0;
var _starting = false;

/// Prepares and runs the app. If that fails, the crash screen, whose "Try
/// again" comes back here. Taps while a start is under way do nothing.
Future<void> _start() async {
  if (_starting) return;
  _starting = true;
  final key = ValueKey(++_attempt);
  try {
    // Hive stores the encrypted boarding-ticket cache (box tickets_v1, key
    // in flutter_secure_storage). Must be initialised before any screen
    // reads it.
    await Hive.initFlutter();
    // Draw behind the status and navigation bars; each screen picks the
    // icon colour.
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    // Decode the splash logo while the native launch screen is still up,
    // so the logo card never draws empty.
    await _precache(
      const AssetImage(TroskyLogo.brightAsset, package: TroskyLogo.package),
    );
  } on Object catch (error, stack) {
    unawaited(reportError(error, stack));
    runApp(
      CrashBoundary.failedToStart(key: key, onRetry: () => unawaited(_start())),
    );
    return;
  } finally {
    _starting = false;
  }
  runApp(
    CrashBoundary(
      key: key,
      child: ProviderScope(
        overrides: [
          // Before signing out, take this phone's push token off the
          // account (app/push/push_service.dart).
          signOutHooksProvider.overrideWith(
            (ref) => [() async => ref.read(pushServiceProvider)?.signingOut()],
          ),
        ],
        child: const TroskyMobileApp(),
      ),
    ),
  );
}

/// Loads [image] into the image cache. A failure is ignored: the image then
/// loads when it is first shown.
Future<void> _precache(ImageProvider image) {
  final loaded = Completer<void>();
  final stream = image.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void done() {
    if (loaded.isCompleted) return;
    loaded.complete();
    // The image cache keeps the decoded image after the listener goes.
    stream.removeListener(listener);
  }

  listener = ImageStreamListener((_, _) => done(), onError: (_, _) => done());
  stream.addListener(listener);
  return loaded.future;
}
