import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../data/call_alert.dart';
import '../data/call_line.dart';
import 'call_controller.dart';

/// The `deep_link` of the push that rings a phone whose app is closed.
const callPushLink = '/calls/current';

/// Keeps this phone reachable for calls: holds [CallLine] open while the
/// backend says this person can be called, and only then, so an app with no
/// trip ahead costs no data and the server no connection.
///
/// It asks when the app opens or returns, and every [askEvery] while open.
/// A passenger's line closes with the app (a push rings them then); a
/// driver's stays, as the trip keeps their app running in the background.
class CallListener extends Notifier<void> {
  static const askEvery = Duration(minutes: 5);

  Timer? _again;
  bool _signedIn = false;
  bool _reachable = false;
  bool _foreground = true;

  @override
  void build() {
    final line = ref.watch(callLineProvider);
    final opened = line.opened.listen((_) => unawaited(_controller.check()));
    final lifecycle = AppLifecycleListener(
      onHide: () {
        _foreground = false;
        _again?.cancel();
        _update();
      },
      onShow: () {
        _foreground = true;
        unawaited(refresh());
      },
    );
    ref
      ..listen(sessionControllerProvider, (_, session) {
        final signedIn = switch (session.value) {
          SessionAuthenticated(:final offline) => !offline,
          _ => false,
        };
        if (signedIn == _signedIn) return;
        _signedIn = signedIn;
        _reachable = false;
        if (signedIn) unawaited(ref.read(callAlertProvider).prepare());
        unawaited(refresh());
      }, fireImmediately: true)
      // The caller hears that they picked up on the same line.
      ..listen(callControllerProvider, (_, _) => _update())
      ..onDispose(() {
        _again?.cancel();
        lifecycle.dispose();
        unawaited(opened.cancel());
        line.close();
      });
  }

  CallController get _controller => ref.read(callControllerProvider.notifier);

  /// Asks the backend for a call, and whether to listen for more.
  Future<void> refresh() async {
    _again?.cancel();
    if (!_signedIn) return _update();
    // In mock mode nobody can call.
    if (ref.read(callLineProvider) is QuietCallLine) return;
    final reachable = await _controller.check();
    if (!ref.mounted) return;
    // No answer: as it was.
    if (reachable != null) _reachable = reachable;
    if (_foreground) _again = Timer(askEvery, () => unawaited(refresh()));
    _update();
  }

  void _update() {
    final inCall = ref.read(callControllerProvider)?.live ?? false;
    final driver = ref.read(appModeControllerProvider).value == AppMode.driver;
    final line = ref.read(callLineProvider);
    if (_signedIn && (inCall || (_reachable && (_foreground || driver)))) {
      line.open();
    } else {
      line.close();
    }
  }
}

final callListenerProvider = NotifierProvider<CallListener, void>(
  CallListener.new,
);
