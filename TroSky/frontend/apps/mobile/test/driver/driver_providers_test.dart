// The driver providers on their own: a new account never sees the last
// one's data, the switch keeps its value when the server refuses, and the
// boarding code refreshes on the server's schedule and stops when closed.

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

UserResponse _user(String id) => UserResponse(
  id: id,
  phoneNumber: '+233200000000',
  isActive: true,
  phoneVerified: true,
  emailVerified: false,
  roles: const ['driver'],
  createdAt: DateTime.utc(2026, 7),
);

/// A session the test switches between accounts.
class _Session extends SessionController {
  @override
  Future<SessionState> build() async => SessionAuthenticated(_user('user-a'));

  void signInAs(String id) =>
      state = AsyncData(SessionAuthenticated(_user(id)));
}

/// Answers for whoever [current] says is signed in.
class _Drivers implements DriverRepository {
  String current = 'Akosua A';
  Result<DriverAvailabilityResponse>? availability;

  @override
  Future<Result<DriverResponse>> getMe() async => Ok(
    DriverResponse(
      id: 'd',
      userId: 'u',
      fullName: current,
      licenseNumber: 'GHA-DL-1',
      licenseExpiry: DateTime.utc(2030),
      status: ApprovalStatus.approved,
      createdAt: DateTime.utc(2026),
    ),
  );

  @override
  Future<Result<DriverAvailabilityResponse>> setAvailability({
    required bool online,
  }) async => availability!;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Trips implements DriverTripRepository {
  final List<Result<BoardingCodeResponse>> answers = [];
  int calls = 0;

  @override
  Future<Result<BoardingCodeResponse>> boardingCode(String tripId) async {
    calls++;
    return answers.length > 1 ? answers.removeAt(0) : answers.first;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Ok<BoardingCodeResponse> _code(String code) => Ok(
  BoardingCodeResponse(
    code: code,
    expiresAt: DateTime.utc(2030),
    refreshAfterSeconds: 30,
  ),
);

void main() {
  test("another account on the phone doesn't see the last driver's "
      'profile', () async {
    final drivers = _Drivers();
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(_Session.new),
        driverRepositoryProvider.overrideWithValue(drivers),
      ],
    );
    addTearDown(container.dispose);
    container.listen(driverProfileProvider, (_, _) {});
    await container.read(sessionControllerProvider.future);
    expect(
      (await container.read(
        driverProfileProvider.future,
      )).valueOrNull?.fullName,
      'Akosua A',
    );

    drivers.current = 'Kwesi B';
    (container.read(sessionControllerProvider.notifier) as _Session).signInAs(
      'user-b',
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      (await container.read(
        driverProfileProvider.future,
      )).valueOrNull?.fullName,
      'Kwesi B',
    );
  });

  test('a refused Offline keeps the switch on and returns why', () async {
    final drivers = _Drivers()
      ..availability = const Err(
        ConflictFailure(
          code: 'PASSENGERS_ON_BOARD',
          message: 'Drop everyone off first.',
        ),
      );
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(_Session.new),
        driverRepositoryProvider.overrideWithValue(drivers),
      ],
    );
    addTearDown(container.dispose);
    container.listen(driverAvailabilityProvider, (_, _) {});
    await container.read(driverAvailabilityProvider.future);
    container.read(driverAvailabilityProvider.notifier).state = const AsyncData(
      true,
    );

    final failure = await container
        .read(driverAvailabilityProvider.notifier)
        .set(online: false);
    expect(failure?.code, 'PASSENGERS_ON_BOARD');
    expect(container.read(driverAvailabilityProvider).value, isTrue);
  });

  group('boarding code', () {
    const trip = '3f2a9c1e-7b4d-4e8a-9c60-1d2e3f4a5b6c';

    ProviderContainer containerWith(_Trips trips) {
      final container = ProviderContainer(
        overrides: [
          sessionControllerProvider.overrideWith(_Session.new),
          driverTripRepositoryProvider.overrideWithValue(trips),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('fetched again when the server says, and not after closing', () {
      fakeAsync((async) {
        final trips = _Trips()
          ..answers.addAll([_code('one'), _code('two'), _code('three')]);
        final container = containerWith(trips);
        final sub = container.listen(boardingCodeProvider(trip), (_, _) {});
        async.flushMicrotasks();
        expect(container.read(boardingCodeProvider(trip)).value?.code, 'one');

        async
          ..elapse(const Duration(seconds: 30))
          ..flushMicrotasks();
        expect(container.read(boardingCodeProvider(trip)).value?.code, 'two');
        expect(trips.calls, 2);

        sub.close();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(minutes: 5));
        expect(trips.calls, 2);
      });
    });

    test('a dropped connection tries again after 10 s; offline does not', () {
      fakeAsync((async) {
        final trips = _Trips()
          ..answers.addAll([const Err(NetworkFailure()), _code('back')]);
        final container = containerWith(trips);
        container.listen(boardingCodeProvider(trip), (_, _) {});
        async.flushMicrotasks();
        expect(container.read(boardingCodeProvider(trip)).hasError, isTrue);
        async
          ..elapse(const Duration(seconds: 10))
          ..flushMicrotasks();
        expect(container.read(boardingCodeProvider(trip)).value?.code, 'back');

        final offline = _Trips()
          ..answers.add(
            const Err(
              ConflictFailure(code: 'DRIVER_OFFLINE', message: 'Go online.'),
            ),
          );
        final other = containerWith(offline);
        other.listen(boardingCodeProvider(trip), (_, _) {});
        async
          ..flushMicrotasks()
          ..elapse(const Duration(minutes: 2));
        expect(offline.calls, 1);
      });
    });
  });
}
