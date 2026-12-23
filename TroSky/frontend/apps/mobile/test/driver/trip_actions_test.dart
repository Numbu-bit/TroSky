// Trip actions without a connection (decision 65): kept in order, shown as
// done, sent by themselves later, also after the app was killed, and only
// ever from the account that made them.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/application/trip_actions.dart';
import 'package:mobile/driver/application/trip_location_reporter.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/driver_home_screen.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../helpers/fakes.dart';
import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;

/// The mock backend behind a connection that can drop.
class FlakyTrips extends MockDriverTripRepository {
  FlakyTrips(super.backend, {required super.tokens});

  /// What every call answers instead of reaching the server.
  AppFailure? failure;

  /// What the trip actions alone answer.
  AppFailure? refusal;

  /// What cash answers alone answer.
  AppFailure? cashRefusal;

  /// The trip actions that reached the server, in order.
  final List<String> reached = [];
  EndTripRequest? ended;

  Future<Result<T>> _call<T>(
    Future<Result<T>> Function() call, [
    String? name,
  ]) async {
    if (failure case final failure?) return Err(failure);
    if (name != null) {
      if (refusal case final refusal?) return Err(refusal);
      reached.add(name);
    }
    return call();
  }

  @override
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) => _call(
    () => super.myTrips(
      statuses: statuses,
      day: day,
      from: from,
      to: to,
      latestFirst: latestFirst,
      limit: limit,
      offset: offset,
    ),
  );

  @override
  Future<Result<List<ManifestEntryResponse>>> manifest(String tripId) =>
      _call(() => super.manifest(tripId));

  @override
  Future<Result<TripStateResponse>> start(String tripId) =>
      _call(() => super.start(tripId), 'start');

  @override
  Future<Result<TripStateResponse>> pause(
    String tripId, [
    PauseTripRequest request = const PauseTripRequest(),
  ]) => _call(() => super.pause(tripId, request), 'pause');

  @override
  Future<Result<TripStateResponse>> resume(String tripId) =>
      _call(() => super.resume(tripId), 'resume');

  @override
  Future<Result<TripStateResponse>> end(
    String tripId, [
    EndTripRequest request = const EndTripRequest(),
  ]) {
    ended = request;
    return _call(() => super.end(tripId, request), 'end');
  }

  @override
  Future<Result<CashAnswerResponse>> recordCash(
    String tripId,
    String bookingId, {
    required bool received,
  }) async => cashRefusal != null && failure == null
      ? Err(cashRefusal!)
      : await _call(
          () => super.recordCash(tripId, bookingId, received: received),
          received ? 'cashReceived' : 'cashNotReceived',
        );

  @override
  Future<Result<AlightResponse>> alight(
    String tripId,
    String bookingPassengerId,
  ) => _call(() => super.alight(tripId, bookingPassengerId), 'dropOff');

  @override
  Future<Result<NoShowResponse>> noShow(
    String tripId,
    String bookingPassengerId,
  ) => _call(() => super.noShow(tripId, bookingPassengerId), 'noShow');
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

late FlakyTrips flaky;

Object flakyTrips() => driverTripRepositoryProvider.overrideWith(
  (ref) => flaky = FlakyTrips(
    ref.watch(mockBackendProvider),
    tokens: () => ref.read(tokenManagerProvider),
  ),
);

Future<TestWorld> _openTrip(WidgetTester tester) async {
  final w = await openDriverHome(tester, overrides: [flakyTrips()]);
  await goOnline(tester);
  await tester.tap(find.text('Open'));
  await settle(tester);
  expect(find.byType(ActiveTripScreen), findsOneWidget);
  return w;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  testWidgets('offline, Start and Pause show as done with a notice; back '
      'online they are sent in order by themselves', (tester) async {
    final w = await _openTrip(tester);
    flaky.failure = const NetworkFailure();

    await _tap(tester, find.text('Start Trip'));
    expect(
      find.text(
        'No connection. "Start Trip" will be sent when you\'re back online.',
      ),
      findsOneWidget,
    );
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Start Trip'), findsNothing);

    await _tap(tester, find.text('Pause'));
    expect(
      find.text(
        "No connection. 2 updates will be sent when you're back online.",
      ),
      findsOneWidget,
    );
    expect(find.text('Resume Trip'), findsOneWidget);
    expect(flaky.reached, isEmpty);
    expect(w.tripActions.saved.values.single, hasLength(2));

    flaky.failure = null;
    await tester.pump(TripActions.backOff.last);
    await settle(tester);
    expect(flaky.reached, ['start', 'pause']);
    expect(find.textContaining('No connection.'), findsNothing);
    expect(find.text('Resume Trip'), findsOneWidget);
    expect(w.tripActions.saved.values.single, isEmpty);
  });

  testWidgets('"Try now" sends at once; Home shows the same notice', (
    tester,
  ) async {
    await _openTrip(tester);
    flaky.failure = const TimeoutFailure();
    await _tap(tester, find.text('Start Trip'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(DriverHomeScreen), findsOneWidget);
    expect(find.textContaining('"Start Trip" will be sent'), findsOneWidget);
    // Under way on the phone already: the switch is locked.
    expect(find.text('Drop off passengers first'), findsOneWidget);

    flaky.failure = null;
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(flaky.reached, ['start']);
    expect(find.textContaining('will be sent'), findsNothing);
  });

  testWidgets('a drop-off waits too, and refreshing offline keeps the trip '
      'and the passenger list', (tester) async {
    final w = await _openTrip(tester);
    final tripId = tester
        .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
        .tripId;
    final signedIn = w.backend.login(
      const LoginRequest(
        identifier: MockBackend.driverPhone,
        password: MockBackend.seedPassword,
      ),
    );
    final references = w.backend.asDriver(
      signedIn.valueOrNull!.accessToken,
      (world, _) => Ok(world.debugTicketReferences(tripId)),
    );
    for (final reference in references.valueOrNull!.take(2)) {
      await flaky.validateTicket(
        tripId,
        ValidateTicketRequest.typed(reference),
      );
    }
    await _tap(tester, find.text('Start Trip'));
    final before = find.text('Drop Off').evaluate().length;
    expect(before, greaterThan(0));

    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Drop Off').first);
    expect(find.text('Drop Off').evaluate().length, before - 1);
    expect(find.text('Dropped off'), findsOneWidget);

    final container = _container(tester);
    container
      ..invalidate(driverTodayTripsProvider)
      ..invalidate(driverManifestProvider);
    await settle(tester);
    expect(find.textContaining('Offline. List saved at'), findsOneWidget);
    expect(find.text('Dropped off'), findsOneWidget);
    expect(find.text('Complete Trip'), findsOneWidget);

    flaky.failure = null;
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(flaky.reached, ['start', 'dropOff']);
    expect(find.textContaining('Offline. List saved at'), findsNothing);
    // The server has it: now they can be rated.
    expect(find.text('Rate'), findsOneWidget);
  });

  testWidgets('"Not here" asks first, then the passenger is off the list; '
      'offline it waits', (tester) async {
    await _openTrip(tester);
    expect(find.text('Not here'), findsNothing); // Not before the trip runs.
    await _tap(tester, find.text('Start Trip'));
    final before = find.text('Not here').evaluate().length;
    expect(before, greaterThan(1));

    await _tap(tester, find.text('Not here').first);
    expect(find.textContaining("isn't here?"), findsOneWidget);
    expect(find.textContaining('They get no refund'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(flaky.reached, ['start']);

    await _tap(tester, find.text('Not here').first);
    await tester.tap(find.text('Not here').last);
    await settle(tester);
    expect(flaky.reached, ['start', 'noShow']);
    expect(
      find.text('Marked as not here. Their seat is free.'),
      findsOneWidget,
    );
    expect(find.text('Not here').evaluate().length, before - 1);

    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Not here').first);
    await tester.tap(find.text('Not here').last);
    await settle(tester);
    expect(find.text('Not here').evaluate().length, before - 2);
    flaky.failure = null;
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(flaky.reached, ['start', 'noShow', 'noShow']);
    expect(find.text('Not here').evaluate().length, before - 2);
  });

  testWidgets('"Not here" before their stop: says why, they stay listed', (
    tester,
  ) async {
    await _openTrip(tester);
    await _tap(tester, find.text('Start Trip'));
    final before = find.text('Not here').evaluate().length;
    flaky.refusal = const ConflictFailure(
      code: 'NOT_AT_PICKUP_YET',
      message: 'no',
    );
    await _tap(tester, find.text('Not here').first);
    await tester.tap(find.text('Not here').last);
    await settle(tester);
    expect(find.text("You haven't reached their stop yet."), findsOneWidget);
    expect(find.text('Not here').evaluate().length, before);
  });

  testWidgets('once they are off, the driver rates them, once', (tester) async {
    final w = await _openTrip(tester);
    final tripId = tester
        .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
        .tripId;
    final signedIn = w.backend.login(
      const LoginRequest(
        identifier: MockBackend.driverPhone,
        password: MockBackend.seedPassword,
      ),
    );
    final reference = w.backend
        .asDriver(
          signedIn.valueOrNull!.accessToken,
          (world, _) => Ok(world.debugTicketReferences(tripId).first),
        )
        .valueOrNull!;
    await flaky.validateTicket(tripId, ValidateTicketRequest.typed(reference));
    await _tap(tester, find.text('Start Trip'));
    expect(find.text('Rate'), findsNothing);
    await _tap(tester, find.text('Drop Off'));
    await _tap(tester, find.text('Rate'));

    final send = find.widgetWithText(TroskyButton, 'Send rating');
    expect(tester.widget<TroskyButton>(send).onPressed, isNull);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();
    await tester.tap(send);
    await settle(tester);
    expect(find.text('Thanks, your rating is saved.'), findsOneWidget);
    expect(find.text('Rate'), findsNothing);
    expect(find.text('Dropped off'), findsOneWidget);
  });

  testWidgets('a refusal straight away says why and keeps nothing', (
    tester,
  ) async {
    final w = await _openTrip(tester);
    flaky.refusal = const ConflictFailure(
      code: 'INVALID_STATE_TRANSITION',
      message: 'no',
    );
    await _tap(tester, find.text('Start Trip'));
    expect(
      find.text("That can't be done at this point of the trip."),
      findsOneWidget,
    );
    expect(find.text('Start Trip'), findsOneWidget);
    expect(w.tripActions.saved.values.single, isEmpty);
  });

  testWidgets('a refusal after waiting is shown until OK', (tester) async {
    await _openTrip(tester);
    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Start Trip'));
    flaky
      ..failure = null
      ..refusal = const ForbiddenFailure(code: 'FORBIDDEN', message: 'no');
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(
      find.text(
        '"Start Trip" didn\'t go through: This trip isn\'t assigned to you.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.textContaining("didn't go through"), findsNothing);
  });

  testWidgets('Complete sends where the bus is now, never an old fix', (
    tester,
  ) async {
    final w = await _openTrip(tester);
    await _tap(tester, find.text('Start Trip'));
    final reporter = _container(
      tester,
    ).read(tripLocationReporterProvider.notifier);
    w.location.permission = LocationPermissionStatus.granted;
    await reporter.retry();
    await settle(tester);
    w.driverGps.add(
      DriverFix(latitude: 5.6, longitude: -0.2, recordedAt: w.now),
    );
    await settle(tester);

    await _tap(tester, find.text('Complete Trip'));
    await tester.tap(find.text('Complete Trip').last);
    await settle(tester);
    expect(flaky.ended?.latitude, 5.6);
    expect(find.text('Trip completed.'), findsWidgets);
  });

  testWidgets('actions saved before the app was killed are sent at the next '
      'start; old ones and another account\'s are not', (tester) async {
    final w = await openDriverHome(tester, overrides: [flakyTrips()]);
    final container = _container(tester);
    final account = container.read(driverAccountProvider)!;
    final trip = (await tester.runAsync(
      () => container.read(driverTodayTripsProvider.future),
    ))!.valueOrNull!.items[1];
    TripAction action(String id, Duration ago) => TripAction(
      id: id,
      kind: TripActionKind.start,
      tripId: trip.tripId,
      at: w.now.subtract(ago),
    );
    w.tripActions.saved
      ..[account] = [
        action('old', const Duration(hours: 13)),
        action('recent', const Duration(minutes: 5)),
      ]
      ..['someone-else'] = [action('theirs', Duration.zero)];
    container.invalidate(tripActionsProvider);
    await settle(tester);
    expect(flaky.reached, ['start']);
    expect(w.tripActions.saved[account], isEmpty);
    expect(w.tripActions.saved['someone-else'], hasLength(1));
  });

  testWidgets('a 401 says nothing about the action: it is kept and sent '
      'once the session works again', (tester) async {
    final w = await _openTrip(tester);
    flaky.refusal = const UnauthorizedFailure(
      code: 'UNAUTHORIZED',
      message: 'no',
    );
    await _tap(tester, find.text('Start Trip'));
    expect(w.tripActions.saved.values.single, hasLength(1));
    expect(find.textContaining("didn't go through"), findsNothing);

    flaky.refusal = null;
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(flaky.reached, ['start']);
    expect(w.tripActions.saved.values.single, isEmpty);
  });

  testWidgets('without an access token (opened offline) nothing is sent until '
      'a refresh works', (tester) async {
    final w = await _openTrip(tester);
    final refreshToken = w.tokens.token;
    await _container(tester).read(tokenManagerProvider).clear();
    await _tap(tester, find.text('Start Trip'));
    expect(flaky.reached, isEmpty);
    expect(w.tripActions.saved.values.single, hasLength(1));

    w.tokens.token = refreshToken;
    await tester.tap(find.text('Try now'));
    await settle(tester);
    expect(flaky.reached, ['start']);
    expect(w.tripActions.saved.values.single, isEmpty);
  });

  testWidgets('completed offline: the GPS stops, and the Trips tab agrees', (
    tester,
  ) async {
    final w = await _openTrip(tester);
    final tripId = tester
        .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
        .tripId;
    await _tap(tester, find.text('Start Trip'));
    w.location.permission = LocationPermissionStatus.granted;
    final container = _container(tester);
    await container.read(tripLocationReporterProvider.notifier).retry();
    await settle(tester);
    expect(
      container.read(tripLocationReporterProvider),
      isA<TripLocationSending>().having((s) => s.tripId, 'trip', tripId),
    );

    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Complete Trip'));
    await tester.tap(find.text('Complete Trip').last);
    await settle(tester);
    // Without a fresh fix the screen looks for the position for 4 s.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(w.tripActions.saved.values.single.single.kind, TripActionKind.end);
    expect(
      container.read(tripLocationReporterProvider),
      isNot(isA<TripLocationSending>().having((s) => s.tripId, 'trip', tripId)),
    );

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Trips'));
    await settle(tester);
    // The day already has one completed trip.
    expect(find.text('Done'), findsNWidgets(2));
  });

  testWidgets('a confirmed Complete is sent even if the driver goes Back while '
      'the phone looks for its position', (tester) async {
    final w = await _openTrip(tester);
    await _tap(tester, find.text('Start Trip'));
    w.location
      ..permission = LocationPermissionStatus.granted
      ..looking = Completer();
    await _tap(tester, find.text('Complete Trip'));
    await tester.tap(find.text('Complete Trip').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(flaky.reached, ['start']);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.byType(ActiveTripScreen), findsNothing);
    expect(flaky.reached, ['start', 'end']);
  });

  test('a saved action survives JSON', () {
    final action = TripAction(
      id: 'a',
      kind: TripActionKind.end,
      tripId: 't',
      at: DateTime.utc(2026, 12, 22, 8),
      latitude: 5.6,
      longitude: -0.2,
    );
    expect(TripAction.fromJson(action.toJson()).toJson(), action.toJson());
  });
}
