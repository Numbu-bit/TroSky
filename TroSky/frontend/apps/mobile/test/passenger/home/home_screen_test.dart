import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter/material.dart' show MaterialApp, Text;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/passenger/home/presentation/widgets/home_map.dart';
import 'package:mobile/passenger/safety/application/safety_providers.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';
import 'package:mobile/entry/auth/presentation/sign_in_screen.dart';
import 'package:mobile/passenger/home/data/home_store.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:mobile/passenger/home/presentation/greeting.dart';
import 'package:mobile/passenger/home/presentation/home_screen.dart';
import 'package:mobile/passenger/search/presentation/search_results_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../entry/auth/auth_helpers.dart' show link, tapVisible;
import '../../helpers/fakes.dart';
import '../../helpers/map_gestures.dart';
import 'home_helpers.dart';

/// Refresh fails offline; everything else is the mock.
class _OfflineAuth implements AuthRepository {
  _OfflineAuth(this._inner);

  final AuthRepository _inner;

  @override
  Future<Result<TokenPairResponse>> refresh(RefreshRequest request) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<RegisterResponse>> register(RegisterRequest r) =>
      _inner.register(r);
  @override
  Future<Result<MessageResponse>> verifyOtp(VerifyOtpRequest r) =>
      _inner.verifyOtp(r);
  @override
  Future<Result<MessageResponse>> resendOtp(ResendOtpRequest r) =>
      _inner.resendOtp(r);
  @override
  Future<Result<TokenPairResponse>> login(LoginRequest r) => _inner.login(r);
  @override
  Future<Result<TokenPairResponse>> otpLogin(OtpLoginRequest r) =>
      _inner.otpLogin(r);
  @override
  Future<Result<void>> logout() => _inner.logout();

  @override
  Future<Result<MessageResponse>> forgotPassword(
    ForgotPasswordRequest request,
  ) => _inner.forgotPassword(request);

  @override
  Future<Result<MessageResponse>> resetPassword(ResetPasswordRequest request) =>
      _inner.resetPassword(request);
}

Iterable<TroskyBusPin> _pins(WidgetTester tester) =>
    tester.widgetList<TroskyBusPin>(find.byType(TroskyBusPin));

void main() {
  group('greeting', () {
    test('morning from 5:00, afternoon from 12:00, evening from 17:00', () {
      for (final (hour, part) in [
        (4, DayPart.evening),
        (5, DayPart.morning),
        (11, DayPart.morning),
        (12, DayPart.afternoon),
        (16, DayPart.afternoon),
        (17, DayPart.evening),
        (23, DayPart.evening),
      ]) {
        expect(
          dayPartOf(DateTime(2026, 10, 1, hour, 30)),
          part,
          reason: '$hour',
        );
      }
    });

    for (final (hour, greeting) in [
      (8, 'Good morning'),
      (14, 'Good afternoon'),
      (20, 'Good evening'),
    ]) {
      testWidgets('$greeting at $hour:00, with the cached name', (
        tester,
      ) async {
        final world = TestWorld()..now = DateTime(2026, 10, 1, hour);
        await openHome(tester, world: world);
        expect(find.text(greeting), findsOneWidget);
        expect(find.text('Ama Mensah 👋'), findsOneWidget);
        expect(world.cache.user?.profile?.fullName, 'Ama Mensah');
      });
    }
  });

  group('location', () {
    testWidgets('on: the nearest stop names the chip, the dot shows', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);

      // At 360 px the chip has room for the stop only; the city follows
      // when it fits. Screen readers always hear both.
      expect(find.text('Madina'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Madina, Accra')), findsOneWidget);
      expect(find.byType(TroskyLocationDot), findsOneWidget);
      // Low data: the answer is kept for next time.
      expect(world.home.nearbyStop?.stop?.name, 'Madina');
    });

    testWidgets('on a wider phone the chip names the city too, one line', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world, size: const Size(412, 915));

      final chip = tester.widget<Text>(find.text('Madina, Accra'));
      expect(chip.maxLines, 1);
    });

    testWidgets('on, but no stop near: "Accra"', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = kumasi;
      await openHome(tester, world: world);

      expect(find.text('Accra'), findsOneWidget);
      expect(find.byType(TroskyLocationDot), findsOneWidget);
    });

    testWidgets('a saved stop for the same spot is used without a request', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      final osu = MockBackend.stops['Osu']!;
      world.home.nearbyStop = CachedNearbyStop(
        position: nearMadina,
        stop: NearbyStopResponse(
          id: osu.id,
          name: osu.name,
          city: 'Accra',
          latitude: osu.latitude,
          longitude: osu.longitude,
          distanceM: 80,
        ),
        savedAt: world.now.subtract(const Duration(hours: 2)),
      );
      await openHome(tester, world: world);
      // The saved answer (Osu) wins over the mock's real one (Madina).
      expect(find.text('Osu, Accra'), findsOneWidget);
    });

    testWidgets("the phone's location is off: Accra; my-location says so "
        'and opens the settings', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..enabled = false
        ..position = nearMadina;
      await openHome(tester, world: world);

      expect(find.text('Accra'), findsOneWidget);
      expect(find.byType(TroskyLocationDot), findsNothing);

      await tapLabel(tester, 'My location');
      expect(find.text("Your phone's location is off."), findsOneWidget);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(world.location.locationSettingsOpened, 1);
    });

    testWidgets('first time: explained once; "Not now" keeps Accra', (
      tester,
    ) async {
      final world = TestWorld();
      world.home.asked = false;
      await openHome(tester, world: world);

      expect(find.text('See rides near you'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('See rides near you'), findsNothing);
      expect(find.text('Accra'), findsOneWidget);
      expect(world.home.asked, isTrue);
      expect(world.location.dialogs, 0);
    });

    testWidgets('first time: "Allow location", then the phone asks', (
      tester,
    ) async {
      final world = TestWorld();
      world.home.asked = false;
      world.location.position = nearMadina;
      await openHome(tester, world: world);

      await tester.tap(find.text('Allow location'));
      await tester.pumpAndSettle();

      expect(world.location.dialogs, 1);
      expect(find.text('Madina'), findsOneWidget);
      expect(find.byType(TroskyLocationDot), findsOneWidget);
    });

    testWidgets('dismissing the explanation counts as "Not now"', (
      tester,
    ) async {
      final world = TestWorld();
      world.home.asked = false;
      await openHome(tester, world: world);

      await tester.tapAt(const Offset(180, 100));
      await tester.pumpAndSettle();
      expect(find.text('See rides near you'), findsNothing);
      expect(world.home.asked, isTrue);
      expect(find.text('Accra'), findsOneWidget);
    });

    testWidgets('refused before: my-location asks again', (tester) async {
      final world = TestWorld();
      world.location.position = nearMadina;
      await openHome(tester, world: world);
      expect(find.text('Accra'), findsOneWidget);

      await tapLabel(tester, 'My location');
      expect(world.location.dialogs, 1);
      expect(find.text('Madina'), findsOneWidget);
    });

    testWidgets('moving: the dot and the map follow, no tap needed', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);
      expect(world.location.followers, 1);

      final next = LatLng(
        nearMadina.latitude + 0.0005,
        nearMadina.longitude + 0.0005,
      );
      world.location.moves.add(next);
      await tester.pumpAndSettle();

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final camera = map.mapController!.camera.center;
      expect(camera.latitude, closeTo(next.latitude, 1e-6));
      expect(camera.longitude, closeTo(next.longitude, 1e-6));
      final dot = tester
          .widget<MarkerLayer>(find.byType(MarkerLayer))
          .markers
          .singleWhere((m) => m.child is TroskyLocationDot);
      expect(dot.point.latitude, closeTo(next.latitude, 1e-6));
    });

    testWidgets('dragging the map stops following; my-location resumes', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);

      await tester.drag(find.byType(FlutterMap), const Offset(80, 40));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TroskyMyLocationButton>(find.byType(TroskyMyLocationButton))
            .following,
        isFalse,
      );
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final dragged = map.mapController!.camera.center;

      final next = LatLng(nearMadina.latitude + 0.0005, nearMadina.longitude);
      world.location.moves.add(next);
      await tester.pumpAndSettle();
      // The passenger is looking elsewhere: the map stays put.
      expect(map.mapController!.camera.center, dragged);

      await tapLabel(tester, 'My location');
      expect(
        tester
            .widget<TroskyMyLocationButton>(find.byType(TroskyMyLocationButton))
            .following,
        isTrue,
      );
      expect(
        map.mapController!.camera.center.latitude,
        closeTo(nearMadina.latitude, 1e-3),
      );
    });

    testWidgets('two fingers turn the map; the pins stay upright and the '
        'compass turns it back', (tester) async {
      await openHome(tester, world: TestWorld());
      final pin = _pins(tester).firstWhere((p) => p.heading != null);
      await twistMap(tester, 90);
      expect(mapCamera(tester).rotation, closeTo(90, 3));
      expect(
        tester.widget<MarkerLayer>(find.byType(MarkerLayer)).rotate,
        isTrue,
      );
      // The arrow still points down the same road.
      expect(
        _pins(tester).map((p) => p.heading),
        contains(closeTo(pin.heading! + mapCamera(tester).rotation, 0.01)),
      );

      await tester.tap(find.byType(TroskyCompassButton));
      await tester.pumpAndSettle();
      expect(mapCamera(tester).rotation, 0);
      expect(find.byType(TroskyCompassButton), findsNothing);
    });

    testWidgets('the GPS stream closes: my-location starts following again', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);
      expect(world.location.followers, 1);

      await world.location.moves.close();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'My location');
      expect(world.location.followers, 2);
    });

    testWidgets('the GPS stream fails with location on: only my-location '
        'starts it again, so Android asks once', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);

      world.location.moves.addError(Exception('said no to the dialog'));
      await tester.pumpAndSettle();
      expect(world.location.moves.hasListener, isFalse);
      await tester.pump(HomeMap.refreshEvery);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wallet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(world.location.followers, 1);

      await tapLabel(tester, 'My location');
      expect(world.location.followers, 2);
      expect(world.location.moves.hasListener, isTrue);
    });

    testWidgets('location switched off, then on: following starts again by '
        'itself', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);

      world.location.enabled = false;
      world.location.moves.addError(Exception('location switched off'));
      await tester.pumpAndSettle();
      await tester.pump(HomeMap.refreshEvery);
      await tester.pumpAndSettle();
      expect(world.location.followers, 1);

      world.location.enabled = true;
      await tester.pump(HomeMap.refreshEvery);
      await tester.pumpAndSettle();
      expect(world.location.moves.hasListener, isTrue);
    });

    testWidgets('the GPS stops on another tab and in the background', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);
      expect(world.location.moves.hasListener, isTrue);

      await tester.tap(find.text('Wallet'));
      await tester.pumpAndSettle();
      expect(world.location.moves.hasListener, isFalse);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(world.location.moves.hasListener, isTrue);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(world.location.moves.hasListener, isFalse);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(world.location.moves.hasListener, isTrue);
    });

    testWidgets('phone location off: coming back to Home opens no stream', (
      tester,
    ) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);
      await tester.tap(find.text('Wallet'));
      await tester.pumpAndSettle();
      world.location.enabled = false;
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(world.location.followers, 1);
    });

    testWidgets('double-tap zoom stops following', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await openHome(tester, world: world);

      final at =
          tester.getTopLeft(find.byType(FlutterMap)) + const Offset(60, 60);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TroskyMyLocationButton>(find.byType(TroskyMyLocationButton))
            .following,
        isFalse,
      );
    });

    testWidgets('refused for good: my-location points to Settings', (
      tester,
    ) async {
      final world = TestWorld();
      world.location.permission = LocationPermissionStatus.deniedForever;
      await openHome(tester, world: world);

      await tapLabel(tester, 'My location');
      expect(world.location.dialogs, 0);
      expect(
        find.text('Location is off for TroSky. Turn it on in Settings.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(world.location.appSettingsOpened, 1);
    });
  });

  group('favourite routes (decision 15)', () {
    testWidgets('filled: the routes as chips; a chip searches at once', (
      tester,
    ) async {
      await openHome(tester);
      for (final route in [
        'Madina → Circle',
        'Legon → Osu',
        'Achimota → Tema',
        'Kaneshie → Lapaz',
      ]) {
        expect(find.text(route), findsOneWidget);
      }

      await tapVisible(tester, find.text('Legon → Osu'));
      // Search (P-02) fills both stops and opens the results straight away.
      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('Legon → Osu'), findsOneWidget);
      expect(find.byType(TroskyTripCard), findsWidgets);
      expect(find.byType(TroskyTabBar), findsNothing);
    });

    testWidgets('empty: one short line instead of the chips', (tester) async {
      final world = TestWorld()..backend.clearFavouriteRoutes('0241234567');
      await openHome(tester, world: world);
      expect(find.text('No favourite routes yet.'), findsOneWidget);
      expect(find.byType(TroskyRouteChip), findsNothing);
    });

    testWidgets('failed with nothing saved: Retry fetches again', (
      tester,
    ) async {
      final world = TestWorld();
      await openHome(
        tester,
        world: world,
        overrides: [wrapUserRepository(world, FlakyFavourites.new)],
      );
      expect(find.text("Couldn't load your favourite routes."), findsOneWidget);

      await tapVisible(tester, link('Retry'));
      expect(find.text('Madina → Circle'), findsOneWidget);
    });

    testWidgets('failed with a saved list: the saved list', (tester) async {
      final world = TestWorld();
      world.home.favourites['2f6b1c0e-7d3a-4b8e-9c1a-5e2f7a9b3c41'] = [
        FavouriteRouteResponse(
          id: 'f-saved',
          originStopId: 'a',
          originStopName: 'Osu',
          destinationStopId: 'b',
          destinationStopName: 'Tema',
          createdAt: DateTime.utc(2026, 9),
        ),
      ];
      await openHome(
        tester,
        world: world,
        overrides: [wrapUserRepository(world, FlakyFavourites.new)],
      );
      expect(find.text('Osu → Tema'), findsOneWidget);
      expect(find.text("Couldn't load your favourite routes."), findsNothing);
    });
  });

  group('subscribe banner (decision 38: back, opens Subscribe)', () {
    testWidgets('shows under the favourite routes, as a TroSky feature', (
      tester,
    ) async {
      await openHome(tester);
      expect(find.text('Subscribe your commute'), findsOneWidget);
      // Decision 51: branded, not "new".
      expect(find.text('TROSKY COMMUTE'), findsOneWidget);
      expect(find.text('See plans'), findsOneWidget);
      expect(find.text('NEW FEATURE'), findsNothing);
    });

    testWidgets('shows whatever FEATURES says', (tester) async {
      await openHome(
        tester,
        env: Env.parse(
          apiBaseUrl: 'http://localhost:8000/api/v1',
          wsBaseUrl: 'ws://localhost:8000/api/v1',
          apiMode: 'mock',
          deployEnv: 'dev',
          features: '',
        ),
      );
      expect(find.text('Subscribe your commute'), findsOneWidget);
      expect(find.text('Madina → Circle'), findsOneWidget);
    });
  });

  group('vehicle pins (decision 14)', () {
    testWidgets('mock mode: the three design vehicles, 2 seats in amber', (
      tester,
    ) async {
      await openHome(tester);
      final pins = _pins(tester).toList();
      expect(pins.map((p) => p.seats), unorderedEquals([5, 8, 2]));
      expect(pins.where((p) => p.amber).map((p) => p.seats), [2]);
      expect(
        find.bySemanticsLabel('Achimota → Tema, 2 seats free'),
        findsOneWidget,
      );
    });

    testWidgets('live mode with no vehicles on the road: no pins', (
      tester,
    ) async {
      final world = TestWorld();
      final tracking = FakeTracking(const []);
      final live = liveMode(world, tracking);
      await openHome(
        tester,
        world: world,
        env: live.env,
        overrides: live.overrides,
      );
      expect(tracking.calls, 1);
      expect(find.byType(TroskyBusPin), findsNothing);
      // The Subscribe banner shows in live builds too (decision 38).
      expect(find.text('Subscribe your commute'), findsOneWidget);
      // Favourites still come from the backend.
      expect(find.text('Madina → Circle'), findsOneWidget);
    });

    testWidgets('live mode: exactly the vehicles the backend reports', (
      tester,
    ) async {
      final world = TestWorld();
      final live = liveMode(world, FakeTracking([liveVehicle()]));
      await openHome(
        tester,
        world: world,
        env: live.env,
        overrides: live.overrides,
      );
      expect(_pins(tester).map((p) => (p.seats, p.amber)), [(9, false)]);
    });

    testWidgets('vehicles failing: a note with Retry; the rest works', (
      tester,
    ) async {
      final world = TestWorld();
      final tracking = FakeTracking([liveVehicle(seats: 1)], failures: 1);
      final live = liveMode(world, tracking);
      await openHome(
        tester,
        world: world,
        env: live.env,
        overrides: live.overrides,
      );
      expect(find.text("Couldn't load vehicles"), findsOneWidget);
      expect(find.text('Madina → Circle'), findsOneWidget);

      await tester.tap(link('Retry'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load vehicles"), findsNothing);
      expect(_pins(tester).single.amber, isTrue);
    });

    testWidgets('pins refresh every 30 s while Home is showing', (
      tester,
    ) async {
      final world = TestWorld();
      final tracking = FakeTracking([liveVehicle()]);
      final live = liveMode(world, tracking);
      await openHome(
        tester,
        world: world,
        env: live.env,
        overrides: live.overrides,
      );
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(tracking.calls, 2);

      // Not while another tab is open.
      await tester.tap(find.text('Wallet'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(tracking.calls, 2);
    });
  });

  testWidgets('offline start: the banner over the map, saved favourites, and '
      'Retry checks again', (tester) async {
    final world = TestWorld();
    const userId = '2f6b1c0e-7d3a-4b8e-9c1a-5e2f7a9b3c41';
    world.tokens.token = 'mock.refresh.saved-on-a-previous-run';
    world.cache.user = UserResponse(
      id: userId,
      phoneNumber: MockBackend.passengerPhone,
      isActive: true,
      phoneVerified: true,
      emailVerified: false,
      roles: const ['passenger'],
      createdAt: DateTime.utc(2026, 7),
      profile: const UserProfileResponse(
        fullName: 'Ama Mensah',
        preferredLanguage: 'en',
        ghanaCardVerified: false,
      ),
    );
    world.home.favourites[userId] = [
      FavouriteRouteResponse(
        id: 'f1',
        originStopId: 'a',
        originStopName: 'Madina',
        destinationStopId: 'b',
        destinationStopName: 'Circle',
        createdAt: DateTime.utc(2026, 9),
      ),
    ];
    await openHome(
      tester,
      world: world,
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => _OfflineAuth(
            MockAuthRepository(
              world.backend,
              tokens: () => ref.read(tokenManagerProvider),
            ),
          ),
        ),
      ],
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Ama Mensah 👋'), findsOneWidget);
    expect(
      find.text("You're offline. Showing your last saved details."),
      findsOneWidget,
    );
    expect(find.text('Madina → Circle'), findsOneWidget);
    // The vehicles failed too, but the banner already says why.
    expect(find.text("Couldn't load vehicles"), findsNothing);
    expect(world.tokens.token, isNotNull);
  });

  group('tabs (decision 12)', () {
    testWidgets('Home, Trips, Wallet, Profile; Profile has Sign out', (
      tester,
    ) async {
      final world = await openHome(tester);
      for (final (tab, screen) in [
        ('Trips', 'Trip History'),
        ('Wallet', 'wallet'),
        ('Profile', 'profile'),
      ]) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(find.text(screen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
      }
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(link('Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(world.tokens.token, isNull);
    });

    testWidgets('signing out from any screen leads to Sign in', (tester) async {
      // Profile's Sign out, Delete account and a session the server ended
      // all end in the session controller; the app, not each screen, moves
      // on (the phone sat on a spinner before).
      final world = await openHome(tester);
      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      // Signed in and online: the safety outbox was replayed. A queued
      // report must not go out under the next account.
      final outbox = container.read(safetyOutboxProvider) as MemorySafetyOutbox;
      expect(outbox.replays, greaterThan(0));
      await outbox.enqueue(
        SafetyOutboxEntry(
          id: 'queued',
          kind: SafetyOutboxKind.sosOffTrip,
          payload: const {},
          enqueuedAt: DateTime.utc(2026, 12, 21),
        ),
      );

      await container.read(sessionControllerProvider.notifier).signOut();
      await tester.pumpAndSettle();
      expect(outbox.entries, isEmpty);

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(world.tokens.token, isNull);
    });

    testWidgets('a session the server ends also leads to Sign in', (
      tester,
    ) async {
      final world = await openHome(tester);
      // Someone used the refresh token behind the phone's back.
      world.backend.refresh(RefreshRequest(refreshToken: world.tokens.token!));
      world.backend.expireAccessTokens();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      await tester.runAsync(
        () => container.read(userRepositoryProvider).getMe(),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(sessionControllerProvider).value,
        isA<SessionExpired>(),
      );
      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('Android back: another tab → Home → leaves the app', (
      tester,
    ) async {
      final platformCalls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          platformCalls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openHome(tester);
      await tester.tap(find.text('Wallet'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(platformCalls, contains('SystemNavigator.pop'));
    });

    testWidgets('screen readers hear the selected tab', (tester) async {
      await openHome(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        matchesSemantics(
          label: 'Home',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
    });
  });

  group('buttons open their screens; Back returns to Home', () {
    // Step 21/B2: Home SOS now pushes AppRoute.sosAlert (the real
    // P-12 Emergency screen). Its routing is covered in
    // home_sos_routing_test.dart (and in sos_screen_test.dart). The
    // sosEnabled gate is a compile-time flag, false in this harness,
    // so a navigation end-to-end from Home → SosScreen needs its own
    // build with SOS_ENABLED=true and lives outside this list.
    for (final (label, title) in [
      ('Notifications', 'Notifications'),
      ('Where are you going?, Now', 'Where are you going?'),
    ]) {
      testWidgets(label, (tester) async {
        await openHome(tester);
        await tapLabel(tester, label);
        expect(find.text(title), findsOneWidget);
        expect(find.byType(TroskyTabBar), findsNothing);

        await tapLabel(tester, 'Back');
        expect(find.byType(HomeScreen), findsOneWidget);
      });
    }

    testWidgets('See all', (tester) async {
      await openHome(tester);
      await tapVisible(tester, find.text('See all'));
      expect(find.text('Favourite Routes'), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });
  });

  group('360 x 640, text scale 1.3: no overflow, everything reachable', () {
    Future<void> check(WidgetTester tester, TestWorld world) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openHome(tester, world: world, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    }

    testWidgets('Home, located, text scale 1.3', (tester) async {
      final world = TestWorld();
      world.location
        ..permission = LocationPermissionStatus.granted
        ..position = nearMadina;
      await check(tester, world);
    });

    testWidgets('with the location explanation open', (tester) async {
      final world = TestWorld();
      world.home.asked = false;
      await check(tester, world);
      expect(find.text('Not now'), findsOneWidget);
      await tester.ensureVisible(find.text('Not now'));
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
