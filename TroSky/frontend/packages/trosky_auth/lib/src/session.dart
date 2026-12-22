import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'providers.dart';
import 'token_manager.dart';
import 'user_cache.dart';

part 'session.g.dart';

/// Who is signed in. While the session is being restored at app start the
/// controller is loading: that is the "unknown" state.
sealed class SessionState {
  const SessionState();
}

/// Nobody is signed in.
final class SessionUnauthenticated extends SessionState {
  const SessionUnauthenticated();
}

/// Signed in as [user]. When [offline], the app started without a network:
/// [user] is the last one seen, and the session hasn't been checked yet.
final class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.user, {this.offline = false});

  final UserResponse user;
  final bool offline;

  /// Role slugs from the backend, e.g. `passenger`, `driver`.
  List<String> get roles => user.roles;
}

/// There was a session, but the backend ended it ([reason]): logged out
/// elsewhere, token reuse, suspension. The user has to sign in again.
final class SessionExpired extends SessionState {
  const SessionExpired(this.reason);

  final AppFailure reason;
}

/// Riverpod retries a failed provider on its own, and `.future` waits
/// through the retries. A restore that fails must fail at once, so the app
/// can move on and offer [SessionController.restore].
Duration? _noRetry(int retryCount, Object error) => null;

/// The session: restores it on app start and signs in and out.
///
/// On start, a saved refresh token is exchanged for a new pair and the user
/// is loaded. Without a network the app still opens, signed in as the last
/// user seen ([SessionAuthenticated.offline]); [restore] checks again, and
/// so does the server answering again after it was offline or unreachable,
/// without Retry (decision 33). Only the backend rejecting the session signs
/// the user out (decision 9).
@Riverpod(keepAlive: true, retry: _noRetry)
class SessionController extends _$SessionController {
  @override
  Future<SessionState> build() async {
    final tokens = ref.watch(tokenManagerProvider);
    final ended = tokens.sessionEnded.listen((reason) async {
      await _cache.clear();
      if (state.value is SessionAuthenticated) {
        state = AsyncData(SessionExpired(reason));
      }
    });
    ref
      ..onDispose(ended.cancel)
      // The server answered (again): an offline session is checked.
      ..listen(serverStatusProvider, (previous, next) {
        if (next == ServerState.awake && previous != ServerState.awake) {
          unawaited(_recoverQuietly());
        }
      });
    return _restore(tokens);
  }

  /// Back online: checks an offline session again. The screens keep what
  /// they show unless the check succeeds.
  Future<void> _recoverQuietly() async {
    if (state.value case SessionAuthenticated(offline: true)) {
      final next = await AsyncValue.guard(() => _restore(_tokens));
      if (next.value case SessionAuthenticated(offline: false)) state = next;
    }
  }

  TokenManager get _tokens => ref.read(tokenManagerProvider);

  AuthRepository get _auth => ref.read(authRepositoryProvider);

  UserCache get _cache => ref.read(userCacheProvider);

  /// Checks the session with the backend again, e.g. when an offline start
  /// gets a network.
  Future<void> restore() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _restore(_tokens));
  }

  Future<SessionState> _restore(TokenManager tokens) async {
    if (!await tokens.hasSavedSession) return const SessionUnauthenticated();
    final refreshed = await tokens.refresh();
    if (refreshed case Err(:final failure)) {
      if (TokenManager.endsSession(failure)) {
        await _cache.clear();
        return SessionExpired(failure);
      }
      return _offline(failure);
    }
    final me = await ref.read(userRepositoryProvider).getMe();
    switch (me) {
      case Ok(:final value):
        await _cache.write(value);
        return SessionAuthenticated(value);
      case Err(:final failure):
        if (!TokenManager.endsSession(failure)) return _offline(failure);
        await _tokens.clear();
        await _cache.clear();
        return SessionExpired(failure);
    }
  }

  /// The last user seen, offline; without one there is nothing to show.
  Future<SessionState> _offline(AppFailure failure) async {
    final cached = await _cache.read();
    if (cached == null) throw failure;
    return SessionAuthenticated(cached, offline: true);
  }

  /// Signs in with a phone number (any form) or email and a password.
  Future<Result<UserResponse>> signIn({
    required String identifier,
    required String password,
    DeviceContext? device,
  }) async => _start(
    await _auth.login(
      LoginRequest(
        identifier: identifier,
        password: password,
        device: device ?? thisDevice(),
      ),
    ),
  );

  /// Asks for a sign-in code. Always "sent" for a well-formed number: the
  /// backend answers the same whether or not the number has an account.
  Future<Result<MessageResponse>> requestSignInCode(String phone) => _auth
      .resendOtp(ResendOtpRequest(target: phone, purpose: OtpPurpose.login));

  /// Sends a new code for [purpose] to [target].
  Future<Result<MessageResponse>> resendCode({
    required String target,
    required OtpPurpose purpose,
  }) => _auth.resendOtp(ResendOtpRequest(target: target, purpose: purpose));

  /// Signs in with a code from [requestSignInCode].
  Future<Result<UserResponse>> signInWithOtp({
    required String target,
    required String code,
    DeviceContext? device,
  }) async => _start(
    await _auth.otpLogin(
      OtpLoginRequest(
        target: target,
        code: code,
        device: device ?? thisDevice(),
      ),
    ),
  );

  /// Creates the account and sends the code. Verify it with
  /// [verifyRegistration], using [RegisterResponse.otpSentTo] as the target.
  Future<Result<RegisterResponse>> register(RegisterRequest request) =>
      _auth.register(request);

  /// Verifies the registration code, then signs in with the phone (or
  /// email) and password just entered: verify-otp returns no tokens.
  Future<Result<UserResponse>> verifyRegistration({
    required String otpTarget,
    required String code,
    required String identifier,
    required String password,
  }) async {
    final verified = await _auth.verifyOtp(
      VerifyOtpRequest(
        target: otpTarget,
        purpose: OtpPurpose.registration,
        code: code,
      ),
    );
    if (verified case Err(:final failure)) return Err(failure);
    return signIn(identifier: identifier, password: password);
  }

  /// Verifies the signed-in account with the code sent to [target] (after
  /// `ACCOUNT_NOT_VERIFIED`, e.g. when booking), then reloads the user.
  Future<Result<UserResponse>> verifyAccount({
    required String target,
    required String code,
  }) async {
    final verified = await _auth.verifyOtp(
      VerifyOtpRequest(
        target: target,
        purpose: OtpPurpose.registration,
        code: code,
      ),
    );
    if (verified case Err(:final failure)) return Err(failure);
    final me = await ref.read(userRepositoryProvider).getMe();
    if (me case Ok(:final value)) {
      await _cache.write(value);
      state = AsyncData(SessionAuthenticated(value));
    }
    return me;
  }

  /// Updates the in-memory session user when a call elsewhere (e.g.
  /// P-24b `change-email/confirm`) returns a refreshed [UserResponse].
  /// Also writes [user] to the on-device cache so a cold start reads
  /// the new email / verification state, not a stale one. No-ops when
  /// the session isn't currently authenticated.
  Future<void> applyUpdatedUser(UserResponse user) async {
    if (state.value is! SessionAuthenticated) return;
    await _cache.write(user);
    state = AsyncData(SessionAuthenticated(user));
  }

  /// Signs out this device.
  ///
  /// The saved refresh token is deleted first: once the backend has
  /// revoked the session it would treat that token as stolen if it were
  /// ever used, and revoke every session of the account. The logout call
  /// is best-effort and bounded by [logoutTimeout]: offline, or with the
  /// server still waking, the session simply expires on the server and
  /// the phone signs out anyway. So it does when the phone's storage
  /// fails: the server's logout normally ends the session then. Offline as
  /// well, a token that couldn't be deleted may sign in again next time.
  Future<void> signOut() async {
    for (final hook in ref.read(signOutHooksProvider)) {
      try {
        await hook().timeout(logoutTimeout);
      } on Object {
        // Best-effort: signing out never waits on, or fails for, a hook.
      }
    }
    for (final step in [
      _tokens.forgetRefreshToken,
      () => _auth.logout().timeout(logoutTimeout),
      _tokens.clear,
      _cache.clear,
    ]) {
      try {
        await step();
      } on Object {
        // The next steps still run.
      }
    }
    state = const AsyncData(SessionUnauthenticated());
  }

  Future<Result<UserResponse>> _start(Result<TokenPairResponse> login) async {
    if (login case Err(:final failure)) return Err(failure);
    await _tokens.save(login.valueOrNull!);
    final me = await ref.read(userRepositoryProvider).getMe();
    switch (me) {
      case Ok(:final value):
        await _cache.write(value);
        state = AsyncData(SessionAuthenticated(value));
      case Err():
        await _tokens.clear();
    }
    return me;
  }
}

/// A plain name for this kind of device, sent at sign-in so Devices &
/// sessions can tell the account's phones apart ("Android phone",
/// "iPhone"). Only the platform: no model, ID or other identifier, and no
/// push token, so the backend doesn't register the device for push here.
DeviceContext thisDevice() => DeviceContext(
  deviceName: kIsWeb
      ? 'Web browser'
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'Android phone',
          TargetPlatform.iOS => 'iPhone',
          TargetPlatform.macOS => 'Mac',
          TargetPlatform.windows => 'Windows PC',
          TargetPlatform.linux || TargetPlatform.fuchsia => 'Computer',
        },
);
