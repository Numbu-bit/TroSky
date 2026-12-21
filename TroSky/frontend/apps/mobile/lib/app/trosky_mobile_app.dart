import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../driver/presentation/widgets/trip_location_host.dart';
import '../l10n/app_localizations.dart';
import '../passenger/trips/application/ticket_providers.dart';
import 'app_lock_gate.dart';
import 'crash_reporting.dart';
import 'push/push_service.dart';
import 'routes.dart';
import 'secure_window.dart';
import 'server_wake_bar.dart';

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
    _lifecycle = AppLifecycleListener(onResume: _wake);
    ref.listenManual<AsyncValue<SessionState>>(
      sessionControllerProvider,
      (_, next) => unawaited(_syncPush(next.value)),
      fireImmediately: true,
    );
  }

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
        ref.read(routerProvider).goNamed(AppRoute.signIn.name);
      }
    });
    return MaterialApp.router(
      title: 'TroSky',
      debugShowCheckedModeBanner: false,
      theme: TroskyTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      // Dark status bar icons unless the screen on top declares its own
      // style; the innermost AnnotatedRegion wins. While the server wakes,
      // its bar is on top, under dark icons.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: TroskySystemUi.darkIcons,
        // The app lock (decision 53) covers everything, the server's bar
        // included; SOS stays reachable from it.
        child: AppLockGate(
          child: TroskyPrivacyCover(
            child: ServerWakeBar(child: TripLocationHost(child: child!)),
          ),
        ),
      ),
    );
  }
}
