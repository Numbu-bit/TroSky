// The Add a place sheet says why Save is off (owner's phone test, 17 Dec
// 2026: "Old Barrier" typed, Save did nothing). A place must be one of
// TroSky's stops, picked from the list.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/favourites/presentation/favourites_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _FakeUser implements UserRepository {
  FavouritePlaceCreateRequest? added;

  @override
  Future<Result<List<FavouritePlaceResponse>>> listFavouritePlaces() async =>
      const Ok([]);

  @override
  Future<Result<List<FavouriteRouteResponse>>> listFavouriteRoutes() async =>
      const Ok([]);

  @override
  Future<Result<FavouritePlaceResponse>> addFavouritePlace(
    FavouritePlaceCreateRequest request,
  ) async {
    added = request;
    return Ok(
      FavouritePlaceResponse(
        id: 'p1',
        kind: request.kind,
        label: request.label ?? 'Home',
        stopId: request.stopId,
        stopName: 'Accra Madina',
        latitude: 5.68,
        longitude: -0.17,
        createdAt: DateTime(2026, 12, 17),
        updatedAt: DateTime(2026, 12, 17),
      ),
    );
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRoutes implements RouteRepository {
  bool fail = false;

  /// `GET /stops/nearby`'s answer.
  List<NearbyStopResponse> near = const [];
  bool nearFails = false;

  @override
  Future<Result<List<NearbyStopResponse>>> nearbyStops({
    required double latitude,
    required double longitude,
    int? radiusM,
    int? limit,
  }) async => nearFails ? const Err(NetworkFailure()) : Ok(near);

  /// When set, searches wait on these, so a test can finish them out of order.
  Map<String, Completer<Result<List<StopResponse>>>>? held;

  @override
  Future<Result<List<StopResponse>>> searchStops(
    String query, {
    int limit = 20,
  }) async {
    if (held?[query] case final c?) return c.future;
    if (fail) return const Err(NetworkFailure());
    return Ok([
      if ('accra madina'.contains(query.toLowerCase()))
        const StopResponse(
          id: 's-madina',
          name: 'Accra Madina',
          latitude: 5.68,
          longitude: -0.17,
        ),
    ]);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeUser user;
  late _FakeRoutes routes;

  Future<void> openAddHome(WidgetTester tester) async {
    user = _FakeUser();
    routes = _FakeRoutes();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userRepositoryProvider.overrideWithValue(user),
          routeRepositoryProvider.overrideWithValue(routes),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: FavouritesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Home'));
    await tester.pumpAndSettle();
  }

  Finder stopField() => find.widgetWithText(TextField, 'Destination stop');

  bool saveEnabled(WidgetTester tester) =>
      tester.widget<TroskyButton>(find.byType(TroskyButton).last).onPressed !=
      null;

  Future<void> typeStop(WidgetTester tester, String text) async {
    await tester.enterText(stopField(), text);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('a stop TroSky does not have: says so, Save stays off', (
    tester,
  ) async {
    await openAddHome(tester);
    await typeStop(tester, 'Kumasi');
    expect(
      find.textContaining('No TroSky stop matches "Kumasi"'),
      findsOneWidget,
    );
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('a known place whose nearest stops fail to load says the search '
      'failed, not that nothing matches', (tester) async {
    await openAddHome(tester);
    routes.nearFails = true;
    await typeStop(tester, 'Old Barrier');
    final l10n = AppLocalizations.of(
      tester.element(find.byType(TextField).first),
    );
    expect(find.text(l10n.favouritePlaceStopSearchFailed), findsOneWidget);
    expect(
      find.text(l10n.favouritePlaceStopNoMatch('Old Barrier')),
      findsNothing,
    );
  });

  testWidgets('a known place with no stop near it says so', (tester) async {
    await openAddHome(tester);
    await typeStop(tester, 'Old Barrier');
    expect(
      find.text("TroSky doesn't stop at or near Old Barrier yet."),
      findsOneWidget,
    );
  });

  testWidgets('a known place without a stop: offers the nearest stops', (
    tester,
  ) async {
    await openAddHome(tester);
    routes.near = const [
      NearbyStopResponse(
        id: 's-kaneshie',
        name: 'Accra Kaneshie',
        latitude: 5.5558,
        longitude: -0.2361,
        distanceM: 10400,
      ),
    ];
    await typeStop(tester, 'Old Barrier');
    expect(
      find.text("TroSky doesn't stop at Old Barrier yet. Nearest stops:"),
      findsOneWidget,
    );
    expect(find.text('10.4 km from Old Barrier'), findsOneWidget);
    expect(saveEnabled(tester), isFalse);

    await tester.tap(find.widgetWithText(ListTile, 'Accra Kaneshie'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nearest stops'), findsNothing);
    await tester.tap(find.text('Save place'));
    await tester.pumpAndSettle();
    expect(user.added?.stopId, 's-kaneshie');
  });

  testWidgets('matches shown: asks to tap one; tapping it turns Save on', (
    tester,
  ) async {
    await openAddHome(tester);
    await typeStop(tester, 'Madina');
    expect(find.text('Tap a stop in the list to choose it.'), findsOneWidget);
    expect(saveEnabled(tester), isFalse);

    await tester.tap(find.widgetWithText(ListTile, 'Accra Madina'));
    await tester.pumpAndSettle();
    expect(find.text('Tap a stop in the list to choose it.'), findsNothing);
    expect(saveEnabled(tester), isTrue);

    await tester.tap(find.text('Save place'));
    await tester.pumpAndSettle();
    expect(user.added?.stopId, 's-madina');
    expect(user.added?.kind, FavouritePlaceKind.home);
  });

  testWidgets('typing after picking un-picks the stop', (tester) async {
    await openAddHome(tester);
    await typeStop(tester, 'Madina');
    await tester.tap(find.widgetWithText(ListTile, 'Accra Madina'));
    await tester.pumpAndSettle();
    expect(saveEnabled(tester), isTrue);

    await typeStop(tester, 'Accra Madinax');
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('search fails: says so', (tester) async {
    await openAddHome(tester);
    routes.fail = true;
    await typeStop(tester, 'Madina');
    expect(find.textContaining("Couldn't search stops"), findsOneWidget);
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('says it is searching; a slow older search does not win', (
    tester,
  ) async {
    await openAddHome(tester);
    const madina = StopResponse(
      id: 's-madina',
      name: 'Accra Madina',
      latitude: 5.68,
      longitude: -0.17,
    );
    final first = Completer<Result<List<StopResponse>>>();
    final second = Completer<Result<List<StopResponse>>>();
    routes.held = {'Ol': first, 'Mad': second};

    await tester.enterText(stopField(), 'Ol');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Searching stops…'), findsOneWidget);
    await tester.enterText(stopField(), 'Mad');
    await tester.pump(const Duration(milliseconds: 300));

    second.complete(const Ok([madina]));
    await tester.pump();
    first.complete(const Ok([]));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Accra Madina'), findsOneWidget);
    expect(find.textContaining('No TroSky stop matches'), findsNothing);
  });
}
