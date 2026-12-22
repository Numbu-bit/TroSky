// A place TroSky doesn't stop at offers the nearest stops (owner's phone
// test, 22 Dec 2026: Kasoa, Old Barrier and Bortianor found nothing).
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/search/domain/known_place.dart';
import 'package:mobile/passenger/search/domain/known_places_data.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'search_helpers.dart';

/// `GET /stops/nearby` answering [near] (null: no connection).
class _Nearby extends ScriptedTrips {
  _Nearby(MockBackend backend, this.near) : super(backend, const []);

  List<NearbyStopResponse>? near;
  final List<(double, double, int?, int?)> asked = [];

  @override
  Future<Result<List<NearbyStopResponse>>> nearbyStops({
    required double latitude,
    required double longitude,
    int? radiusM,
    int? limit,
  }) async {
    asked.add((latitude, longitude, radiusM, limit));
    return switch (near) {
      final near? => Ok(near),
      null => const Err(NetworkFailure()),
    };
  }
}

void main() {
  group('findKnownPlace', () {
    String? named(String query) => findKnownPlace(query)?.name;

    test('the places from the phone test', () {
      expect(named('Kasoa'), 'Kasoa');
      expect(named('old barrier'), 'Old Barrier');
      expect(named('Bortianor'), 'Bortianor');
    });

    test('part of a name, other spellings, spaces and "Accra"', () {
      expect(named('Bort'), 'Bortianor');
      expect(named('bortiano'), 'Bortianor');
      expect(named('La'), 'La');
      expect(named('37'), '37 Station');
      expect(named('  KASOA,  Accra '), 'Kasoa');
      expect(named('Accra Kasoa'), 'Kasoa');
      expect(named('mall'), 'Accra Mall');
      expect(named('aden'), 'Adenta');
    });

    test('one letter wrong still finds it', () {
      expect(named('Kassoa'), 'Kasoa');
      expect(named('Kasoaa'), 'Kasoa');
      expect(named('Bortianur'), 'Bortianor');
    });

    test('does not guess between places that fit equally', () {
      expect(named('barrier'), isNull);
      expect(named('junction'), isNull);
    });

    test('an exact name beats one that starts with it', () {
      const places = [
        KnownPlace('Dome Crossing', 5.6, -0.2),
        KnownPlace('Dome', 5.6, -0.2),
      ];
      expect(findKnownPlace('dome', places: places)?.name, 'Dome');
      expect(findKnownPlace('cross', places: places)?.name, 'Dome Crossing');
    });

    test('nothing for other towns, short or empty text', () {
      for (final q in ['Kumasi', 'Ka', '', '  ', '??', 'soa']) {
        expect(named(q), isNull, reason: q);
      }
    });

    test('every place is in or around Accra, and named once', () {
      final names = <String>{};
      for (final p in knownPlaces) {
        expect(p.latitude, inInclusiveRange(5.4, 6.0), reason: p.name);
        expect(p.longitude, inInclusiveRange(-0.7, 0.45), reason: p.name);
        for (final n in [p.name, ...p.otherNames]) {
          expect(names.add(n.toLowerCase()), isTrue, reason: n);
          expect(findKnownPlace(n)?.name, p.name, reason: n);
        }
      }
    });
  });

  test('both sources are named under Open-source licenses', () async {
    registerKnownPlacesCredit();
    final entry = await LicenseRegistry.licenses.firstWhere(
      (e) => e.packages.contains('Accra places'),
    );
    final text = entry.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('World Bank'));
    expect(text, contains('CC BY 4.0'));
    expect(text, contains('© OpenStreetMap contributors'));
  });

  testWidgets('a place without a stop: its nearest stops, tap to choose', (
    tester,
  ) async {
    final world = morning();
    final routes = _Nearby(world.backend, null);
    routes.near = world.backend
        .nearbyStops(latitude: 5.55, longitude: -0.33, radiusM: 20000, limit: 3)
        .valueOrNull;
    await openSearch(
      tester,
      world: world,
      overrides: [routeRepositoryProvider.overrideWithValue(routes)],
    );
    routes.asked.clear();
    await typeStop(tester, 'to', 'Bortianor');

    expect(
      find.text("TroSky doesn't stop at Bortianor yet. Nearest stops:"),
      findsOneWidget,
    );
    expect(find.textContaining('No stops match'), findsNothing);
    final (_, _, radius, limit) = routes.asked.single;
    expect((radius, limit), (20000, 3));
    expect(find.textContaining(' km from Bortianor'), findsNWidgets(3));

    await chooseStop(tester, 'Lapaz');
    expect(
      tester.widget<TextField>(searchField('to')).controller!.text,
      'Lapaz',
    );
  });

  testWidgets('a real stop wins, however its place is typed', (tester) async {
    final world = morning();
    final routes = _Nearby(world.backend, const []);
    await openSearch(
      tester,
      world: world,
      overrides: [routeRepositoryProvider.overrideWithValue(routes)],
    );
    for (final (typed, stop) in const [
      ('Madina, Accra', 'Madina'),
      ('Kwame Nkrumah Circle', 'Circle'),
      ('Nkrumah Circle', 'Circle'),
      ('Abeka Lapaz', 'Lapaz'),
      ('Achimota Station', 'Achimota'),
      ('Osu, Accra', 'Osu'),
    ]) {
      await typeStop(tester, 'to', typed);
      expect(find.textContaining("doesn't stop at"), findsNothing);
      expect(find.text(stop), findsWidgets, reason: typed);
    }
    // Home's own request aside, none asked what is near the place.
    expect(routes.asked.where((a) => a.$3 == 20000), isEmpty);
  });

  testWidgets('La is not Lapaz', (tester) async {
    final world = morning();
    final routes = _Nearby(world.backend, const []);
    await openSearch(
      tester,
      world: world,
      overrides: [routeRepositoryProvider.overrideWithValue(routes)],
    );
    await typeStop(tester, 'to', 'La, Accra');
    expect(find.text("TroSky doesn't stop at or near La yet."), findsOneWidget);
  });

  testWidgets('no stop near it, no connection, then Retry', (tester) async {
    final world = morning();
    final routes = _Nearby(world.backend, null);
    await openSearch(
      tester,
      world: world,
      overrides: [routeRepositoryProvider.overrideWithValue(routes)],
    );
    await typeStop(tester, 'to', 'Kasoa');
    expect(find.text("Couldn't search stops."), findsOneWidget);

    routes.near = const [];
    await tester.tap(find.textContaining('Retry', findRichText: true));
    await tester.pumpAndSettle();
    expect(
      find.text("TroSky doesn't stop at or near Kasoa yet."),
      findsOneWidget,
    );
  });

  testWidgets('a place nobody knows still says no match', (tester) async {
    await openSearch(tester, world: morning());
    await typeStop(tester, 'to', 'Kumasi');
    expect(find.text('No stops match "Kumasi".'), findsOneWidget);
  });
}
