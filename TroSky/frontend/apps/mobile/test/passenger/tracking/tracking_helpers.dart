// One booking and its trip for the live tracking tests (P-11), with the
// socket replaced by a list of updates.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/tracking/application/tracking_providers.dart';
import 'package:mobile/passenger/tracking/data/trip_tracking_service.dart';
import 'package:mobile/passenger/tracking/domain/track_trip_args.dart';
import 'package:mobile/passenger/tracking/presentation/track_trip_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../helpers/fakes.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/passenger/home/application/home_providers.dart';
import 'package:mobile/passenger/home/data/home_store.dart';

class MockTracking implements TripTrackingService {
  MockTracking(this._updates);
  final List<TripTrackingUpdate> _updates;
  final _controller = StreamController<TripTrackingUpdate>.broadcast();

  int pauseCount = 0;
  int resumeCount = 0;

  @override
  Stream<TripTrackingUpdate> start(String tripId) {
    // Emit as a microtask so listeners attach first.
    scheduleMicrotask(() {
      for (final u in _updates) {
        _controller.add(u);
      }
    });
    return _controller.stream;
  }

  void push(TripTrackingUpdate update) => _controller.add(update);

  void fail(AppFailure failure) => _controller.addError(failure);

  @override
  void pause() => pauseCount++;

  @override
  void resume() => resumeCount++;

  @override
  void dispose() {
    _controller.close();
  }
}

class RecordingTelemetry implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

final trackNow = DateTime.utc(2026, 11, 17, 8, 1);

/// One booking and its trip, as they stand: a test changes the fields.
class TrackWorld
    implements
        BookingRepository,
        RouteRepository,
        TicketRepository,
        TrackingRepository {
  BookingResponse booking = trackBooking();
  bool boarded = false;
  final etaStops = <String?>[];

  @override
  Future<Result<BookingResponse>> get(String bookingId) async => Ok(booking);

  @override
  Future<Result<TripDetailResponse>> trip(String tripId) async =>
      Ok(trackTrip());

  @override
  Future<Result<TripSeatsResponse>> tripSeats(
    String tripId, {
    String? originStopId,
    String? destinationStopId,
  }) async => const Ok(
    TripSeatsResponse(
      tripId: 't1',
      vehicleId: 'v1',
      totalSeats: 1,
      availableSeats: 0,
      seats: [
        TripSeatResponse(
          id: 'seat-uuid',
          seatNumber: '4',
          rowNumber: 1,
          columnNumber: 1,
          seatType: SeatType.standard,
          isAvailable: false,
        ),
      ],
    ),
  );

  @override
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId) async =>
      Ok([
        TicketResponse(
          id: 'k1',
          ticketReference: 'TKT-1',
          bookingId: bookingId,
          bookingPassengerId: 'p1',
          tripId: 't1',
          status: TicketStatus.issued,
          issuedAt: trackNow,
          expiresAt: trackNow,
          validatedAt: boarded ? trackNow : null,
          qrToken: '',
        ),
      ]);

  @override
  Future<Result<EtaResponse>> tripEta(
    String tripId, {
    String? destinationStopId,
  }) async {
    etaStops.add(destinationStopId);
    return Ok(
      EtaResponse(
        distanceKm: '4.0',
        durationMinutes: 12,
        etaAt: trackNow.add(const Duration(minutes: 12)),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BookingResponse trackBooking({
  BookingStatus status = BookingStatus.confirmed,
  TripStatus trip = TripStatus.inProgress,
  String from = 's1',
}) => BookingResponse(
  id: 'b1',
  bookingReference: 'TRK-TEST',
  tripId: 't1',
  status: status,
  originStopId: from,
  destinationStopId: 's2',
  passengerCount: 1,
  fareAmount: '6.00',
  platformFee: '0.00',
  totalAmount: '6.00',
  createdAt: DateTime.utc(2026, 11, 17),
  passengers: const [
    BookingPassengerResponse(
      id: 'p1',
      seatId: 'seat-uuid',
      fullName: 'Kofi Mensah',
    ),
  ],
  trip: BookingTripSummaryResponse(
    scheduledDepartureAt: DateTime.utc(2026, 11, 17, 8, 30),
    routeName: 'Madina → Circle',
    originStopName: 'Madina',
    destinationStopName: 'Circle',
    status: trip,
  ),
);

TripDetailResponse trackTrip() => TripDetailResponse(
  id: 't1',
  routeId: 'r1',
  scheduledDepartureAt: DateTime.utc(2026, 11, 17, 8, 30),
  status: TripStatus.inProgress,
  fareAmount: '12.00',
  routeName: 'Madina - Circle',
  originStopId: 's1',
  originStopName: 'Madina',
  destinationStopId: 's2',
  destinationStopName: 'Circle',
  vehicle: const TripVehicleResponse(
    registrationNumber: 'GR-4821',
    type: VehicleType.minibus,
    makeModel: 'Toyota Hiace',
    capacity: 15,
  ),
  driver: TripDriverResponse(
    id: 'd1',
    fullName: 'Kofi Mensah',
    avatarUrl: null,
    averageRating: 4.8,
    ratingCount: 112,
  ),
  ridersCount: 7,
  seatsTotal: 15,
  availableSeats: 8,
  stops: const [
    StopResponse(id: 's1', name: 'Madina', latitude: 5.66, longitude: -0.17),
    StopResponse(id: 'm', name: 'Legon', latitude: 5.63, longitude: -0.18),
    StopResponse(id: 's2', name: 'Circle', latitude: 5.56, longitude: -0.20),
    StopResponse(id: 's3', name: 'Kaneshie', latitude: 5.55, longitude: -0.23),
  ],
);

TripTrackingUpdate busAt(
  double latitude,
  double longitude, {
  Duration age = Duration.zero,
}) => TripTrackingUpdate(
  location: LiveLocationResponse(
    tripId: 't1',
    latitude: latitude,
    longitude: longitude,
    recordedAt: trackNow.subtract(age),
  ),
  source: TripTrackingSource.webSocket,
);

Widget trackHost({
  required MockTracking service,
  required TelemetryService telemetry,
  bool disableAnimations = false,
  TrackWorld? world,
  double textScale = 1,
  TripDetailResponse? trip,
}) => ProviderScope(
  overrides: [
    bookingRepositoryProvider.overrideWithValue(world ??= TrackWorld()),
    routeRepositoryProvider.overrideWithValue(world),
    ticketRepositoryProvider.overrideWithValue(world),
    trackingRepositoryProvider.overrideWithValue(world),
    clockProvider.overrideWithValue(() => trackNow),
    locationServiceProvider.overrideWithValue(FakeLocationService()),
    homeStoreProvider.overrideWithValue(InMemoryHomeStore(asked: true)),
    mapTileProviderFactoryProvider.overrideWithValue(FlatTileProvider.new),
    tripTrackingServiceProvider('t1').overrideWithValue(service),
    telemetryProvider.overrideWithValue(telemetry),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: disableAnimations,
        textScaler: TextScaler.linear(textScale),
      ),
      child: TrackTripScreen(
        args: TrackTripArgs(booking: world.booking, trip: trip ?? trackTrip()),
      ),
    ),
  ),
);
