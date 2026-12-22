import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/passenger/home/application/home_providers.dart';
import 'package:mobile/passenger/home/data/home_store.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../helpers/fakes.dart';

/// Counts the nearest-stop requests; all of them fail, as offline.
class _FailingRoutes extends Fake implements RouteRepository {
  int nearbyStopRequests = 0;

  @override
  Future<Result<List<NearbyStopResponse>>> nearbyStops({
    required double latitude,
    required double longitude,
    int? radiusM,
    int? limit,
  }) async {
    nearbyStopRequests++;
    return const Err(NetworkFailure());
  }
}

void main() {
  const start = LatLng(5.6685, -0.1657);
  const metres = Distance();

  late FakeLocationService location;
  late _FailingRoutes routes;
  late ProviderContainer container;

  Future<void> settle() => pumpEventQueue();

  setUp(() async {
    location = FakeLocationService(
      permission: LocationPermissionStatus.granted,
      position: start,
    );
    routes = _FailingRoutes();
    container = ProviderContainer(
      overrides: [
        locationServiceProvider.overrideWithValue(location),
        homeStoreProvider.overrideWithValue(InMemoryHomeStore(asked: true)),
        routeRepositoryProvider.overrideWithValue(routes),
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(signedIn: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(nearestStopProvider, (_, _) {});
    container.read(locationControllerProvider.notifier).startFollowing();
    await settle();
  });

  LatLng position() => container.read(locationControllerProvider).position!;

  test('live fixes ask for the nearest stop once per 500 m, even when the '
      'requests fail', () async {
    final before = routes.nearbyStopRequests;
    expect(before, 1);
    // 1,200 m north in 10 m steps: 120 fixes.
    for (var m = 10; m <= 1200; m += 10) {
      location.moves.add(metres.offset(start, m, 0));
      await settle();
    }
    expect(metres(start, position()), closeTo(1200, 5));
    expect(routes.nearbyStopRequests - before, 2);
  });

  test('the nearest stop is asked for again when back online', () async {
    final session =
        container.read(sessionControllerProvider.notifier)
            as FakeSessionController;
    final user =
        (container.read(sessionControllerProvider).value!
                as SessionAuthenticated)
            .user;
    session.state = AsyncData(SessionAuthenticated(user, offline: true));
    await settle();
    final before = routes.nearbyStopRequests;
    session.state = AsyncData(SessionAuthenticated(user));
    await settle();
    expect(routes.nearbyStopRequests - before, 1);
  });

  test('my-location keeps a live fix over a coarser one close by', () async {
    final live = metres.offset(start, 60, 0);
    location.moves.add(live);
    await settle();
    // The one-off fix still says [start], 60 m away.
    await container.read(locationControllerProvider.notifier).locate();
    expect(position(), live);

    // Far apart, the live fix is out of date: take the new one.
    location.position = metres.offset(start, 900, 0);
    await container.read(locationControllerProvider.notifier).locate();
    expect(position(), location.position);
  });
}
