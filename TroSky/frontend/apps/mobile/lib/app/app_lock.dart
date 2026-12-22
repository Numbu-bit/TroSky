// H3 of the 21 Nov 2026 pre-launch audit: an optional local app lock.
//
// What the lock does (decision 53):
//   - Off by default; turned on in Profile → Privacy & security (passenger)
//     or on the driver Profile.
//   - Turning it on or off asks for the fingerprint, face or phone PIN
//     first, so someone holding an unlocked phone can't just switch it off.
//   - Per user, saved on the phone. Never saves an "unlocked" flag.
//   - Opening the app with a saved session locks it. Coming back after
//     [appLockGrace] or more in the background locks it. A fresh sign-in
//     (password or code just typed) doesn't.
//   - Signing out turns it off for that session.
//   - SOS stays reachable from the lock screen (app_lock_gate.dart): a
//     passenger in trouble must not have to unlock first.
//
// On Android local_auth needs a FlutterFragmentActivity, and iOS needs
// NSFaceIDUsageDescription: both came with PR 203, so APP_LOCK_ENABLED
// defaults to true.
//
// What it is not: a server-side control. The setting is a per-user boolean
// on the phone and fails open when it can't be read; the server still
// guards every action. It also doesn't hide the app-switcher preview (only
// screens with FLAG_SECURE do).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_auth/trosky_auth.dart';

/// Time in the background after which coming back asks to unlock again.
/// 30 s: answering a notification or glancing at another app doesn't
/// re-prompt; leaving the phone on a table does.
const Duration appLockGrace = Duration(seconds: 30);

/// Kill switch: `--dart-define=APP_LOCK_ENABLED=false` hides the setting
/// and never locks, whatever people turned on. On by default since PR 203
/// (FlutterFragmentActivity, NSFaceIDUsageDescription) is on main.
const bool appLockEnabled = bool.fromEnvironment(
  'APP_LOCK_ENABLED',
  defaultValue: true,
);

/// [appLockEnabled], as a provider so tests can turn the lock on.
final appLockEnabledProvider = Provider<bool>((ref) => appLockEnabled);

/// How a fingerprint, face or PIN check ended.
enum AppLockAuthResult {
  /// It matched.
  matched,

  /// The person cancelled or it didn't match.
  cancelled,

  /// The phone couldn't ask (no plugin, a platform error).
  unavailable,
}

/// The lock's state.
enum AppLockState {
  /// Off, or nobody is signed in.
  disabled,

  /// Reading the saved setting: cover the app, but don't prompt yet.
  checking,

  /// Content is covered until the person unlocks.
  locked,

  /// On, and unlocked.
  unlocked,
}

/// The phone's own fingerprint, face or PIN check. A seam for tests.
abstract interface class AppLockAuthenticator {
  /// Whether this phone has a screen lock the app can ask for.
  Future<bool> isSupported();

  /// Asks for the fingerprint, face or PIN, saying [reason].
  Future<AppLockAuthResult> authenticate(String reason);
}

class LocalAuthAuthenticator implements AppLockAuthenticator {
  LocalAuthAuthenticator([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isSupported() async {
    // A browser has no local_auth plugin.
    if (kIsWeb) return false;
    try {
      // The PIN, pattern or password counts too (biometricOnly: false),
      // so a phone without a fingerprint can still use the lock.
      return await _auth.isDeviceSupported();
    } on PlatformException {
      // The phone didn't say. The prompt will: taking it for "no lock"
      // would let a withdrawal through unasked.
      return true;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<AppLockAuthResult> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      return ok ? AppLockAuthResult.matched : AppLockAuthResult.cancelled;
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('AppLock prompt failed: ${e.code}');
      return AppLockAuthResult.unavailable;
    } on MissingPluginException {
      return AppLockAuthResult.unavailable;
    }
  }
}

final appLockAuthenticatorProvider = Provider<AppLockAuthenticator>(
  (ref) => LocalAuthAuthenticator(),
);

/// The time, replaceable in tests.
final appLockClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Shared-preferences key for "app lock on", per user id.
@visibleForTesting
String appLockPrefKey(String userId) => 'app_lock.enabled.$userId';

class AppLockController extends Notifier<AppLockState> {
  String? _userId;
  DateTime? _backgroundedAt;

  /// Set once this app run has seen nobody signed in. A session that
  /// starts after that is a sign-in the person just did; one that starts
  /// before it was restored from storage.
  bool _seenSignedOut = false;

  /// True while the phone's prompt is up: the prompt itself sends the app
  /// to the background (the PIN screen is another activity), which must
  /// not count as leaving.
  bool _prompting = false;

  /// The app is in the background now (between hide and resume).
  bool _hidden = false;

  /// Bumped on every session change, so a slow read of the setting for an
  /// earlier session can't overwrite the state for the current one.
  int _epoch = 0;

  @override
  AppLockState build() {
    if (!ref.watch(appLockEnabledProvider)) return AppLockState.disabled;
    _userId = null;
    _backgroundedAt = null;
    _seenSignedOut = false;
    ref.listen<AsyncValue<SessionState>>(
      sessionControllerProvider,
      (_, next) => _onSession(next.value),
    );
    final session = ref.read(sessionControllerProvider).value;
    if (session is SessionUnauthenticated || session is SessionExpired) {
      _seenSignedOut = true;
    }
    if (session is SessionAuthenticated) {
      // Already signed in when the lock first loads: a restored session.
      _userId = session.user.id;
      unawaited(_hydrate(session.user.id, lockIfOn: true));
      return AppLockState.checking;
    }
    return AppLockState.disabled;
  }

  void _onSession(SessionState? next) {
    if (next is SessionUnauthenticated || next is SessionExpired) {
      _seenSignedOut = true;
    }
    // Still loading: nothing new to act on.
    if (next == null) return;
    final nextId = next is SessionAuthenticated ? next.user.id : null;
    if (nextId == _userId) return;
    _epoch++;
    _userId = nextId;
    _backgroundedAt = null;
    if (nextId == null) {
      // Signed out (or the server ended the session).
      state = AppLockState.disabled;
      return;
    }
    // Restored from storage locks; a sign-in the person just did doesn't.
    state = AppLockState.checking;
    unawaited(_hydrate(nextId, lockIfOn: !_seenSignedOut));
  }

  Future<void> _hydrate(String userId, {required bool lockIfOn}) async {
    final epoch = _epoch;
    bool on;
    try {
      final prefs = await SharedPreferences.getInstance();
      on = prefs.getBool(appLockPrefKey(userId)) ?? false;
    } on Object {
      // The setting can't be read: open rather than lock the person out
      // of their tickets and SOS. The server still guards every action.
      on = false;
    }
    if (epoch != _epoch || !ref.mounted) return;
    state = !on
        ? AppLockState.disabled
        : (lockIfOn ? AppLockState.locked : AppLockState.unlocked);
  }

  /// Whether this phone can use the lock (has a screen lock set).
  Future<bool> supported() =>
      ref.read(appLockAuthenticatorProvider).isSupported();

  /// Whether the lock is on for the signed-in person.
  bool get isOn =>
      state == AppLockState.locked || state == AppLockState.unlocked;

  /// Whether the phone's prompt is up now.
  bool get prompting => _prompting;

  /// Turns the lock on after a successful check now.
  Future<AppLockAuthResult> enable(String reason) => _set(true, reason);

  /// Turns the lock off after a successful check now.
  Future<AppLockAuthResult> disable(String reason) => _set(false, reason);

  Future<AppLockAuthResult> _set(bool on, String reason) async {
    final userId = _userId;
    if (userId == null || _prompting) return AppLockAuthResult.cancelled;
    final result = await _prompt(reason);
    if (result != AppLockAuthResult.matched) {
      // A sticky prompt can stay up while the phone sits unattended: time
      // away during it still counts once it didn't match. Still hidden:
      // the resume decides.
      if (!_hidden) _lockIfAwayTooLong();
      return result;
    }
    // Matched: the person just proved who they are. If the app is still
    // hidden, the 30 s start again from now.
    _backgroundedAt = _hidden ? ref.read(appLockClockProvider)() : null;
    if (userId != _userId) return AppLockAuthResult.cancelled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(appLockPrefKey(userId), on);
    } on Object {
      return AppLockAuthResult.unavailable;
    }
    state = on ? AppLockState.unlocked : AppLockState.disabled;
    return AppLockAuthResult.matched;
  }

  /// Asks for the fingerprint, face or PIN before a sensitive action, such
  /// as a withdrawal, whether or not the lock is on. Goes through here so
  /// the prompt's own trip to the background doesn't lock the app.
  Future<AppLockAuthResult> confirm(String reason) async {
    if (_prompting) return AppLockAuthResult.cancelled;
    final userId = _userId;
    final result = await _prompt(reason);
    if (!ref.mounted) return AppLockAuthResult.cancelled;
    if (result != AppLockAuthResult.matched) {
      if (!_hidden) _lockIfAwayTooLong();
      return result;
    }
    _backgroundedAt = _hidden ? ref.read(appLockClockProvider)() : null;
    // Someone else signed in meanwhile: this proof isn't theirs.
    return userId == _userId ? result : AppLockAuthResult.cancelled;
  }

  /// Asks to unlock. True when unlocked (or there was nothing to unlock).
  Future<bool> unlock(String reason) async {
    if (state != AppLockState.locked) return state != AppLockState.checking;
    if (_prompting) return false;
    final ok = await _prompt(reason) == AppLockAuthResult.matched;
    if (ok && state == AppLockState.locked) {
      state = AppLockState.unlocked;
      _backgroundedAt = null;
    }
    return ok;
  }

  /// The app went to the background. Recorded even while a prompt is up;
  /// whether it counts is decided once the prompt ends.
  void noteBackgrounded() {
    _hidden = true;
    if (state != AppLockState.unlocked) return;
    _backgroundedAt ??= ref.read(appLockClockProvider)();
  }

  /// The app is back. Locks if it was away for [appLockGrace] or more.
  /// True when that locked it. While a prompt is up, the prompt itself may
  /// have sent the app away: nothing locks until it ends.
  bool noteResumed() {
    _hidden = false;
    if (_prompting) return false;
    return _lockIfAwayTooLong();
  }

  bool _lockIfAwayTooLong() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (since == null || state != AppLockState.unlocked) return false;
    final away = ref.read(appLockClockProvider)().difference(since);
    if (away < appLockGrace) return false;
    state = AppLockState.locked;
    return true;
  }

  Future<AppLockAuthResult> _prompt(String reason) async {
    _prompting = true;
    try {
      return await ref.read(appLockAuthenticatorProvider).authenticate(reason);
    } finally {
      _prompting = false;
    }
  }
}

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(
  AppLockController.new,
);
