import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../calls/presentation/call_host.dart';
import '../driver/presentation/widgets/trip_location_host.dart';
import '../passenger/safety/application/safety_providers.dart';
import '../passenger/trips/application/ticket_providers.dart';
import 'appearance.dart';
import 'app_language.dart';
import 'app_lock_gate.dart';
import 'crash_reporting.dart';
import 'push/push_service.dart';
import 'routes.dart';
import 'secure_window.dart';
import 'server_wake_bar.dart';
import 'update_gate.dart';

class TroskyMobileApp extends ConsumerStatefulWidget {
  const TroskyMobileApp({super.key});

  @override
  ConsumerState<TroskyMobileApp> createState() => _TroskyMobileAppState();
}

class _TroskyMobileAppState extends ConsumerState<TroskyMobileApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Wake the server as soon as the app opens, and when it comes back
    // after a while (decision 33): it answers quicker when it's needed.
    _wake();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _wake();
        if (ref.read(sessionControllerProvider).value case SessionAuthenticated(
          offline: false,
        )) {
          _replaySafety();
        }
      },
    );
    ref.listenManual<AsyncValue<SessionState>>(sessionControllerProvider, (
      _,
      next,
    ) {
      unawaited(_syncPush(next.value));
      // Signed in and online (at start, or back online after starting
      // offline): send any SOS or report an app kill or a lost
      // connection left behind.
      if (next.value case SessionAuthenticated(offline: false)) {
        _replaySafety();
      }
    }, fireImmediately: true);
  }

  /// Sends what the safety outbox still holds. It never throws: the next
  /// start or resume tries again.
  void _replaySafety() => unawaited(
    ref
        .read(safetyOutboxProvider)
        .replay(ref.read(safetyRepositoryProvider))
        .catchError(
          (Object error, StackTrace stack) => reportError(error, stack),
        ),
  );

  /// Registers this phone for push notifications while someone is signed
  /// in (when the build has push settings).
  Future<void> _syncPush(SessionState? session) async {
    final push = ref.read(pushServiceProvider);
    if (push == null) return;
    try {
      switch (session) {
        case SessionAuthenticated(offline: false):
          await push.signedIn();
        case SessionExpired():
          await push.sessionEnded();
        default:
          break;
      }
    } on Object catch (error, stack) {
      // Push is a bonus: the app works without it.
      unawaited(reportError(error, stack));
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _wake() => unawaited(ref.read(serverWakeProvider)?.ready());

  @override
  Widget build(BuildContext context) {
    // On the move from signed in to signed out: wipe + rotate the
    // sensitive ticket cache's key, and leave the signed-in screens for
    // Sign in. Covers every way out: Profile's Sign out, deleting the
    // account, the driver screens, the tester menu (which then moves on
    // to Welcome) and a session the server ended.
    ref.listen<AsyncValue<SessionState>>(sessionControllerProvider, (
      prev,
      next,
    ) {
      final wasSignedIn = prev?.value is SessionAuthenticated;
      // Signed out here, or the server ended the session (signed out
      // elsewhere, a reused token, a suspended account).
      final nowSignedOut =
          next.value is SessionUnauthenticated || next.value is SessionExpired;
      if (wasSignedIn && nowSignedOut) {
        unawaited(ref.read(ticketCacheProvider).wipeAndRotate());
        // One person's queued SOS or report never goes out under the
        // next person's account.
        unawaited(ref.read(safetyOutboxProvider).clear());
        ref.read(routerProvider).goNamed(AppRoute.signIn.name);
      }
    });
    final dark = isDarkAppearance(
      ref.watch(appearanceProvider),
      MediaQuery.platformBrightnessOf(context),
    );
    return TroskyAppearanceScope(
      dark: dark,
      builder: (_) => MaterialApp.router(
        title: 'TroSky',
        debugShowCheckedModeBanner: false,
        theme: TroskyTheme.current(),
        locale: ref.watch(languageProvider),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: ref.watch(appLocalesProvider),
        routerConfig: ref.watch(routerProvider),
        // Dark status bar icons unless the screen on top declares its own
        // style; the innermost AnnotatedRegion wins. While the server wakes,
        // its bar is on top, under dark icons.
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: TroskySystemUi.darkIcons,
          // The app lock (decision 53) covers everything, the server's bar
          // and a forced update (decision 48) included; SOS stays reachable
          // from it.
          child: AppLockGate(
            child: TroskyPrivacyCover(
              child: UpdateGate(
                child: ServerWakeBar(
                  child: CallHost(child: TripLocationHost(child: child!)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
