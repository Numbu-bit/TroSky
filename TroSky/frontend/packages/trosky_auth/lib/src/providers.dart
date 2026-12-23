import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'app_mode.dart';
import 'token_manager.dart';
import 'token_storage.dart';
import 'user_cache.dart';

part 'providers.g.dart';

/// Build-time settings (`--dart-define-from-file`).
@Riverpod(keepAlive: true)
Env env(Ref ref) => Env.fromDefines();

@Riverpod(keepAlive: true)
RefreshTokenStore refreshTokenStore(Ref ref) => const SecureRefreshTokenStore();

@Riverpod(keepAlive: true)
TokenManager tokenManager(Ref ref) {
  final manager = TokenManager(
    store: ref.watch(refreshTokenStoreProvider),
    // Read lazily: the repository's client needs this manager.
    refresh: (token) => ref
        .read(authRepositoryProvider)
        .refresh(RefreshRequest(refreshToken: token)),
  );
  ref.onDispose(manager.dispose);
  return manager;
}

/// Wakes the server before requests are sent (decision 29). None in mock
/// mode.
@Riverpod(keepAlive: true)
ServerWake? serverWake(Ref ref) {
  final env = ref.watch(envProvider);
  if (env.apiMode != ApiMode.live) return null;
  final wake = ServerWake.forApi(env.apiBaseUrl);
  ref.onDispose(wake.dispose);
  return wake;
}

/// The server's state for screens. Always awake in mock mode.
@Riverpod(keepAlive: true)
class ServerStatus extends _$ServerStatus {
  @override
  ServerState build() {
    final wake = ref.watch(serverWakeProvider);
    if (wake == null) return ServerState.awake;
    final changes = wake.changes.listen((next) => state = next);
    ref.onDispose(changes.cancel);
    return wake.state;
  }
}

/// The HTTP client every live repository shares.
@Riverpod(keepAlive: true)
Dio apiClient(Ref ref) {
  final dio = createApiClient(
    env: ref.watch(envProvider),
    tokens: () => ref.read(tokenManagerProvider),
    wake: ref.watch(serverWakeProvider),
  );
  ref.onDispose(dio.close);
  return dio;
}

/// The in-memory backend behind `API_MODE=mock`. Its drivers accept booking
/// requests, or answer as `--dart-define=MOCK_DRIVER=moveThenAccept` (or
/// `decline`, `rotate` to take turns, or `none` for nobody) says. The
/// seeded passenger has a week of bookings in every status (Trips tab).
///
/// H6 belt-and-braces: C4's `Env.parse` already rejects a prod build that
/// asks for mock mode, so this provider is normally never read in a store
/// APK. If a future wiring bug ever selects it anyway, the `StateError`
/// here aborts at the point of damage instead of silently serving
/// MockBackend's seed fixtures to real users.
@Riverpod(keepAlive: true)
MockBackend mockBackend(Ref ref) {
  final env = ref.watch(envProvider);
  if (env.deployEnv == DeployEnv.prod) {
    throw StateError(
      'MockBackend was requested in a DEPLOY_ENV=prod build; '
      'C4 should have rejected this at Env.parse. Refusing to serve '
      'seed fixtures to production users.',
    );
  }
  const script = String.fromEnvironment('MOCK_DRIVER', defaultValue: 'accept');
  return MockBackend(
    driverScript: MockDriverScript.named(script),
    bookingHistory: true,
    digitalDiscountPercent: 5,
  );
}

/// How long each mock call takes, so loading states can be seen.
@Riverpod(keepAlive: true)
Duration mockLatency(Ref ref) => const Duration(milliseconds: 600);

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveAuthRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockAuthRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveUserRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockUserRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

@Riverpod(keepAlive: true)
DeviceRepository deviceRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveDeviceRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockDeviceRepository(),
    };

/// Work that must reach the backend while the user is still signed in,
/// run by [SessionController.signOut] before the session ends: e.g. the
/// app removing this phone's push token, so the next person to use it
/// doesn't get this account's notifications. Each is best-effort.
@Riverpod(keepAlive: true)
List<Future<void> Function()> signOutHooks(Ref ref) => [];

@Riverpod(keepAlive: true)
DriverRepository driverRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveDriverRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockDriverRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// The driver's trips, booking requests, boarding and earnings.
@Riverpod(keepAlive: true)
DriverTripRepository driverTripRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveDriverTripRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockDriverTripRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Stops and routes. The mock answers from fixed Accra stops.
@Riverpod(keepAlive: true)
RouteRepository routeRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveRouteRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockRouteRepository(
        ref.watch(mockBackendProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Live vehicle positions. Only the mock invents vehicles (decision 14).
@Riverpod(keepAlive: true)
TrackingRepository trackingRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveTrackingRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockTrackingRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Seat holds and bookings.
@Riverpod(keepAlive: true)
BookingRepository bookingRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveBookingRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockBookingRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Calls between a passenger and their driver through the app.
@Riverpod(keepAlive: true)
CallRepository callRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveCallRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockCallRepository(
        latency: ref.watch(mockLatencyProvider),
        callingAsDriver: () =>
            ref.read(appModeControllerProvider).value == AppMode.driver,
      ),
    };

/// Boarding tickets issued for confirmed bookings (one per seat).
@Riverpod(keepAlive: true)
TicketRepository ticketRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveTicketRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockTicketRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// The fleet owner's fleets, vehicles, documents, seat layouts and drivers
/// (the fleet web app).
@Riverpod(keepAlive: true)
FleetRepository fleetRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveFleetRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockFleetRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Paying for bookings, the wallet and saved mobile money numbers.
@Riverpod(keepAlive: true)
PaymentRepository paymentRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LivePaymentRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockPaymentRepository(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// Safety: SOS alerts + incident reports.
@Riverpod(keepAlive: true)
SafetyRepository safetyRepository(Ref ref) =>
    switch (ref.watch(envProvider).apiMode) {
      ApiMode.live => LiveSafetyRepository(ref.watch(apiClientProvider)),
      ApiMode.mock => MockSafetyRepository(
        tokens: () => ref.read(tokenManagerProvider),
        latency: ref.watch(mockLatencyProvider),
      ),
    };

/// On the web, in memory only: like the sign-in (troskySecureStorage), who
/// used the app last doesn't stay in the browser for the next person at a
/// shared computer.
@Riverpod(keepAlive: true)
UserCache userCache(Ref ref) =>
    kIsWeb ? InMemoryUserCache() : SecureUserCache(SharedPreferencesAsync());
