// The driver's GPS reaches the server while a trip needs it (audit P0,
// 20 Dec 2026): from shortly before departure, while boarding, under way
// and paused; never faster than the server takes it; and it stops, or
// says why it can't start, when it should.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/application/trip_location_reporter.dart';
import 'package:mobile/passenger/home/application/home_providers.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../helpers/fakes.dart';

final _now = DateTime.utc(2026, 12, 21, 8);

UserResponse _user() => UserResponse(
  id: 'user-a',
  phoneNumber: '+233200000000',
  isActive: true,
  phoneVerified: true,
  emailVerified: false,
  roles: const ['driver'],
  createdAt: DateTime.utc(2026, 7),
);

class _Session extends SessionController {
  @override
  Future<SessionState> build() async => SessionAuthenticated(_user());
}

DriverTripSummary _trip({
  TripStatus status = TripStatus.inProgress,
  Duration departsIn = Duration.zero,
}) => DriverTripSummary(
  tripId: 'trip-1',
  routeId: 'r',
  routeName: 'Madina - Circle',
  originStopName: 'Madina',
  destinationStopName: 'Circle',
  scheduledDepartureAt: _now.add(departsIn),
  status: status,
  seatsTotal: 14,
  seatsBooked: 3,
  boardedCount: 0,
  driverResponse: TripAnswer.accepted,
);

class _Trips implements DriverTripRepository {
  _Trips(this.trips);

  List<DriverTripSummary> trips;
  final List<LocationPingRequest> pings = [];
  Result<LiveLocationResponse>? answer;
  int listed = 0;

  @override
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) async {
    listed++;
    return Ok(
      Paginated(items: trips, total: trips.length, limit: limit, offset: 0),
    );
  }

  @override
  Future<Result<LiveLocationResponse>> reportLocation(
    String tripId,
    LocationPingRequest request,
  ) async {
    pings.add(request);
    return answer ??
        Ok(
          LiveLocationResponse(
            tripId: tripId,
            latitude: request.latitude,
            longitude: request.longitude,
            recordedAt: request.recordedAt ?? _now,
            tripStatus: trips.first.status,
          ),
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Gps implements DriverPositionSource {
  final StreamController<DriverFix> fixes = StreamController.broadcast();
  int started = 0;
  String? title;

  @override
  Stream<DriverFix> watch({
    required String notificationTitle,
    required String notificationText,
  }) {
    started++;
    title = notificationTitle;
    return fixes.stream;
  }

  void fix({double accuracy = 8, bool mocked = false}) => fixes.add(
    DriverFix(
      latitude: 5.6698,
      longitude: -0.1667,
      recordedAt: _now,
      speedKmh: 32,
      headingDegrees: 90,
      accuracyMeters: accuracy,
      isMocked: mocked,
    ),
  );
}

/// A permission dialog that stays open until the test closes it.
class _OpenDialog extends FakeLocationService {
  _OpenDialog() : super(dialogAnswer: LocationPermissionStatus.denied);

  Completer<void>? showing;

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    final dialog = showing;
    if (dialog == null) return super.requestPermission();
    dialogs++;
    await dialog.future;
    return permission = dialogAnswer;
  }
}

class _Setup {
  _Setup({
    List<DriverTripSummary>? trips,
    FakeLocationService? location,
    this.refuseFake = false,
  }) : trips = _Trips(trips ?? [_trip()]),
       location =
           location ??
           FakeLocationService(permission: LocationPermissionStatus.granted);

  final bool refuseFake;
  final _Trips trips;
  final FakeLocationService location;
  final gps = _Gps();
  DateTime now = _now;
  bool foreground = true;
  late final ProviderContainer container = ProviderContainer(
    overrides: [
      sessionControllerProvider.overrideWith(_Session.new),
      driverTripRepositoryProvider.overrideWithValue(trips),
      locationServiceProvider.overrideWithValue(location),
      driverPositionSourceProvider.overrideWithValue(gps),
      refuseFakeGpsProvider.overrideWithValue(refuseFake),
      clockProvider.overrideWithValue(() => now),
      appInForegroundProvider.overrideWithValue(() => foreground),
    ],
  );

  /// Starts the reporter and lets it read today's trips.
  Future<void> start() async {
    container.listen(tripLocationReporterProvider, (_, _) {});
    await settle();
  }

  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  TripLocationState get state => container.read(tripLocationReporterProvider);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a trip under way sends its position, with speed, heading and '
      'accuracy', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();

    expect(s.state, isA<TripLocationSending>());
    expect(s.gps.started, 1);
    s.gps.fix();
    await s.settle();

    expect(s.trips.pings, hasLength(1));
    final ping = s.trips.pings.single;
    expect(ping.latitude, 5.6698);
    expect(ping.speedKmh, 32);
    expect(ping.headingDegrees, 90);
    expect(ping.accuracyMeters, 8);
    expect(ping.recordedAt, _now);
    expect(
      (s.state as TripLocationSending).lastSentAt,
      _now,
      reason: 'the screen can tell the position is going out',
    );
  });

  test("the driver's map gets the trip's fixes, but no made-up or very rough "
      'ones', () async {
    final s = _Setup(refuseFake: true);
    addTearDown(s.container.dispose);
    await s.start();
    MapFix? shown() => s.container.read(driverMapFixProvider);

    s.gps.fix(mocked: true);
    await s.settle();
    s.gps.fix(accuracy: TripLocationReporter.worstAccuracyMeters + 1);
    await s.settle();
    expect(shown(), isNull);

    s.gps.fix();
    await s.settle();
    expect(shown()?.position.latitude, 5.6698);
    expect(shown()?.position.longitude, -0.1667);
    expect(shown()?.at, _now);
  });

  test('fixes faster than the server takes them wait; the newest goes '
      'next', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();

    s.gps.fix();
    await s.settle();
    s.gps.fix();
    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(1), reason: 'under 5 s since the last');

    s.now = _now.add(TripLocationReporter.sendEvery);
    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(2));
  });

  test('a rough fix is not sent', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();

    s.gps.fix(accuracy: 400);
    await s.settle();
    expect(s.trips.pings, isEmpty);
  });

  test('a made-up position is not sent; a real one is, once it comes '
      'back (decision 69)', () async {
    final s = _Setup(refuseFake: true);
    addTearDown(s.container.dispose);
    await s.start();

    s.gps.fix(mocked: true);
    await s.settle();
    expect(s.trips.pings, isEmpty);
    expect(s.state, isA<TripLocationFake>());
    expect(
      s.container.read(tripLocationReporterProvider.notifier).freshFix(),
      isNull,
      reason: 'nor recorded as where the trip ended',
    );

    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(1));
    expect(s.state, isA<TripLocationSending>());
  });

  test('test builds may drive with a mock-location app', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();
    s.gps.fix(mocked: true);
    await s.settle();
    expect(s.trips.pings, hasLength(1));
  });

  test('a trip that leaves in an hour sends nothing yet; 25 minutes '
      'before, it starts', () async {
    final s = _Setup(
      trips: [
        _trip(
          status: TripStatus.scheduled,
          departsIn: const Duration(hours: 1),
        ),
      ],
    );
    addTearDown(s.container.dispose);
    await s.start();
    expect(s.state, isA<TripLocationIdle>());
    expect(s.gps.started, 0);

    s.now = _now.add(const Duration(minutes: 36));
    s.container.invalidate(driverTodayTripsProvider);
    await s.settle();
    expect(s.state, isA<TripLocationSending>());
    expect(s.gps.started, 1);
  });

  test('a finished trip stops the GPS', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();
    expect(s.gps.started, 1);

    s.trips.trips = [_trip(status: TripStatus.completed)];
    s.container.invalidate(driverTodayTripsProvider);
    await s.settle();
    expect(s.state, isA<TripLocationIdle>());
    expect(s.gps.fixes.hasListener, isFalse);
  });

  test('when the server moves the trip along, today\'s trips reload', () async {
    final s = _Setup(trips: [_trip(status: TripStatus.boarding)]);
    addTearDown(s.container.dispose);
    await s.start();
    final listed = s.trips.listed;

    s.trips.answer = Ok(
      LiveLocationResponse(
        tripId: 'trip-1',
        latitude: 5.6,
        longitude: -0.1,
        recordedAt: _now,
        tripStatus: TripStatus.inProgress,
      ),
    );
    s.gps.fix();
    await s.settle();
    expect(s.trips.listed, listed + 1);
  });

  test('the server refusing too many pings waits a minute', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();
    s.trips.answer = const Err(
      RateLimitedFailure(code: 'RATE_LIMIT_EXCEEDED', message: 'Slow down.'),
    );
    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(1));

    s.now = _now.add(const Duration(seconds: 30));
    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(1));

    s.now = _now.add(const Duration(seconds: 61));
    s.gps.fix();
    await s.settle();
    expect(s.trips.pings, hasLength(2));
  });

  test("someone else's trip stops for good", () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();
    s.trips.answer = const Err(
      ForbiddenFailure(code: 'FORBIDDEN', message: 'Not your trip.'),
    );
    s.gps.fix();
    await s.settle();
    expect(s.state, isA<TripLocationIdle>());
    expect(s.gps.started, 1, reason: 'not started again after the reload');
  });

  test(
    'location switched off: the trip screen is told, nothing starts',
    () async {
      final s = _Setup(
        location: FakeLocationService(
          permission: LocationPermissionStatus.granted,
          enabled: false,
        ),
      );
      addTearDown(s.container.dispose);
      await s.start();
      expect(
        s.state,
        isA<TripLocationBlocked>().having((b) => b.gpsOff, 'gpsOff', isTrue),
      );
      expect(s.gps.started, 0);

      s.location.enabled = true;
      await s.container.read(tripLocationReporterProvider.notifier).retry();
      await s.settle();
      expect(s.state, isA<TripLocationSending>());
    },
  );

  test('asks for the permission once when the trip starts, not again on '
      'its own', () async {
    final s = _Setup(
      location: FakeLocationService(
        dialogAnswer: LocationPermissionStatus.denied,
      ),
    );
    addTearDown(s.container.dispose);
    await s.start();
    expect(s.location.dialogs, 1);
    expect(
      s.state,
      isA<TripLocationBlocked>().having((b) => b.gpsOff, 'gpsOff', isFalse),
    );

    s.container.invalidate(driverTodayTripsProvider);
    await s.settle();
    expect(s.location.dialogs, 1);

    s.location.dialogAnswer = LocationPermissionStatus.granted;
    await s.container.read(tripLocationReporterProvider.notifier).retry();
    await s.settle();
    expect(s.location.dialogs, 2);
    expect(s.state, isA<TripLocationSending>());
  });

  test('a trip that comes due in the background starts when the app is in '
      'front again', () async {
    final s = _Setup()..foreground = false;
    addTearDown(s.container.dispose);
    await s.start();
    expect(s.gps.started, 0, reason: 'Android refuses the service here');
    expect(s.location.dialogs, 0);
    expect(s.state, isA<TripLocationIdle>());

    s.foreground = true;
    s.container.read(tripLocationReporterProvider.notifier).resumed();
    await s.settle();
    expect(s.gps.started, 1);
    expect(s.state, isA<TripLocationSending>());
  });

  test('"Turn on" while the permission dialog brings the app back opens one '
      'stream, not two', () async {
    final dialog = _OpenDialog();
    final s = _Setup(location: dialog);
    addTearDown(s.container.dispose);
    await s.start();
    expect(s.state, isA<TripLocationBlocked>());

    // The driver taps "Turn on"; the dialog is up.
    dialog.showing = Completer<void>();
    final reporter = s.container.read(tripLocationReporterProvider.notifier);
    final retried = reporter.retry();
    await s.settle();
    expect(dialog.dialogs, 2);

    // They allow it: the phone grants, the app is resumed, and only then
    // does the dialog's answer reach the first check.
    dialog
      ..dialogAnswer = LocationPermissionStatus.granted
      ..permission = LocationPermissionStatus.granted;
    reporter.resumed();
    await s.settle();
    dialog.showing!.complete();
    await retried;
    await s.settle();
    expect(s.gps.started, 1);
    expect(s.gps.fixes.hasListener, isTrue);
    expect(s.state, isA<TripLocationSending>());

    s.trips.trips = [_trip(status: TripStatus.completed)];
    s.container.invalidate(driverTodayTripsProvider);
    await s.settle();
    expect(s.gps.fixes.hasListener, isFalse, reason: 'no stream left behind');
  });

  test('a stream with no fix for 30 s starts again when the driver comes '
      'back', () async {
    final s = _Setup();
    addTearDown(s.container.dispose);
    await s.start();
    final reporter = s.container.read(tripLocationReporterProvider.notifier);

    s.now = _now.add(const Duration(seconds: 10));
    s.gps.fix();
    await s.settle();
    s.now = _now.add(const Duration(seconds: 20));
    reporter.resumed();
    await s.settle();
    expect(s.gps.started, 1, reason: 'fixes are coming');

    s.now = _now.add(const Duration(minutes: 1));
    reporter.resumed();
    await s.settle();
    expect(s.gps.started, 2);
    expect(s.state, isA<TripLocationSending>());
  });
}
