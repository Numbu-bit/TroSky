// The driver's day for `API_MODE=mock`: assigned trips, booking requests,
// manifests and earnings for the seeded driver, following the rules in
// backend/app/services/{trip,ticket,booking_acceptance}_service.py and the
// error codes in backend/app/core/exceptions.py. Sample data only.

import 'package:trosky_core/trosky_core.dart';

import '../dto/booking_dto.dart' show BookingStatus;
import '../dto/driver_dto.dart' show ApprovalStatus;
import '../dto/driver_trip_dto.dart';
import '../dto/paginated.dart';
import '../dto/payment_dto.dart' show PaymentChannel;
import '../dto/route_dto.dart'
    show StopResponse, TripDetailResponse, TripStatus;
import '../dto/ticket_dto.dart';
import '../dto/tracking_dto.dart';
import 'mock_boarding_code.dart';

/// The trip-status moves the backend allows (`_ALLOWED_TRANSITIONS`).
const Map<TripStatus, Set<TripStatus>> _allowed = {
  TripStatus.scheduled: {
    TripStatus.boarding,
    TripStatus.inProgress,
    TripStatus.cancelled,
  },
  TripStatus.boarding: {TripStatus.inProgress, TripStatus.cancelled},
  TripStatus.inProgress: {
    TripStatus.paused,
    TripStatus.completed,
    TripStatus.cancelled,
  },
  TripStatus.paused: {TripStatus.inProgress, TripStatus.cancelled},
  TripStatus.completed: {},
  TripStatus.cancelled: {},
};

/// The share of each fare a driver earns in the mock (the backend's
/// `DRIVER_EARNINGS_SHARE_PERCENT` default is 80).
const double _driverShare = 0.80;

class MockDriverWorld {
  MockDriverWorld(this._now, {required this.driverId}) {
    _seed();
  }

  /// A driver with nothing assigned yet.
  MockDriverWorld.empty() : _now = DateTime.now, driverId = '';

  final DateTime Function() _now;

  /// The seeded driver's profile id: the only driver with trips.
  final String driverId;

  final List<_Trip> _trips = [];
  final List<_Request> _requests = [];
  final List<EarningsTripResponse> _earned = [];
  int _counter = 0;

  /// The Online/Offline switch. Starts off, as a new day would.
  bool online = false;
  DateTime? onlineChangedAt;

  /// A passenger books the driver's next scheduled trip: a new request,
  /// as the backend offers one (for tests of the request alert).
  void addRequest({String passengerName = 'Kofi Asante'}) {
    final trip = _trips.firstWhere(
      (t) => t.status == TripStatus.scheduled,
      orElse: () => _trips.first,
    );
    _counter++;
    _requests.add(
      _Request(
        bookingId: _id(),
        offerId: _id(),
        reference: 'TSK-${8000 + _counter}',
        trip: trip,
        passengerName: passengerName,
        seats: const ['4'],
        from: trip.from,
        to: trip.to,
        expiresAt: _now().add(const Duration(seconds: 120)),
      ),
    );
  }

  // ---- reads ----------------------------------------------------------

  Result<Paginated<DriverTripSummary>> myTrips({
    List<TripStatus>? statuses,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) {
    final matches = [
      for (final trip in _trips)
        if ((statuses == null ||
                statuses.isEmpty ||
                statuses.contains(trip.status)) &&
            (from == null || !_day(trip.departure).isBefore(_day(from))) &&
            (to == null || !_day(trip.departure).isAfter(_day(to))))
          trip,
    ]..sort((a, b) => a.departure.compareTo(b.departure));
    final rows = latestFirst ? matches.reversed : matches;
    return Ok(_page(rows.map((t) => t.summary()).toList(), limit, offset));
  }

  Result<Paginated<BookingRequestResponse>> bookingRequests({
    String? tripId,
    int limit = 20,
    int offset = 0,
  }) {
    final now = _now();
    _requests.removeWhere((r) => !r.expiresAt.isAfter(now));
    final open = [
      for (final r in _requests)
        if (tripId == null || r.trip.id == tripId) r,
    ]..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    return Ok(_page(open.map((r) => r.response(now)).toList(), limit, offset));
  }

  Result<List<ManifestEntryResponse>> manifest(String tripId) =>
      _assigned(tripId).map((t) => [for (final p in t.passengers) p.entry()]);

  /// Without [from] and [to], the current period up to today.
  Result<EarningsSummaryResponse> earnings({
    EarningsPeriod period = EarningsPeriod.week,
    DateTime? from,
    DateTime? to,
  }) {
    final today = _day(to ?? _now());
    final start = from != null
        ? _day(from)
        : switch (period) {
            EarningsPeriod.day => today,
            EarningsPeriod.week => today.subtract(
              Duration(days: today.weekday - 1),
            ),
            EarningsPeriod.month => DateTime(today.year, today.month),
          };
    final buckets = <EarningsBucketResponse>[];
    var total = 0.0;
    var trips = 0;
    var cursor = start;
    while (!cursor.isAfter(today)) {
      final next = switch (period) {
        EarningsPeriod.day => cursor.add(const Duration(days: 1)),
        EarningsPeriod.week => cursor.add(const Duration(days: 7)),
        EarningsPeriod.month => DateTime(cursor.year, cursor.month + 1),
      };
      final inBucket = [
        for (final e in _earned)
          if (!e.departureAt.isBefore(cursor) && e.departureAt.isBefore(next))
            e,
      ];
      final sum = inBucket.fold(0.0, (s, e) => s + double.parse(e.amount));
      buckets.add(
        EarningsBucketResponse(
          start: cursor,
          total: sum.toStringAsFixed(2),
          tripsCount: inBucket.length,
        ),
      );
      total += sum;
      trips += inBucket.length;
      cursor = next;
    }
    return Ok(
      EarningsSummaryResponse(
        period: period,
        currency: 'GHS',
        total: total.toStringAsFixed(2),
        tripsCount: trips,
        pendingWithdrawalsTotal: '0.00',
        buckets: buckets,
      ),
    );
  }

  Result<Paginated<EarningsTripResponse>> earningsTrips({
    DateTime? from,
    DateTime? to,
    int limit = 20,
    int offset = 0,
  }) {
    final end = _day(to ?? _now()).add(const Duration(days: 1));
    final start = _day(from ?? _now());
    final rows = [
      for (final e in _earned)
        if (!e.departureAt.isBefore(start) && e.departureAt.isBefore(end)) e,
    ]..sort((a, b) => b.departureAt.compareTo(a.departureAt));
    return Ok(_page(rows, limit, offset));
  }

  /// `GET /driver-trips/{trip_id}/payments` (trip_service.get_receipts):
  /// every seat on the manifest paid the trip's fare; the mock alternates
  /// mobile money and the wallet so the channel breakdown has two rows.
  Result<TripPaymentsResponse> tripPayments(
    String tripId,
  ) => _assigned(tripId).map((trip) {
    final fare = double.parse(trip.fare);
    final receipts = [
      for (final (i, p) in trip.passengers.indexed)
        SeatReceiptResponse(
          bookingReference: p.reference,
          passengerName: p.name,
          seatLabel: p.seat,
          amount: trip.fare,
          channel: i.isEven ? PaymentChannel.mtnMomo : PaymentChannel.wallet,
          paidAt: trip.createdAt.add(Duration(minutes: 5 + i)),
        ),
    ];
    final byChannel = <PaymentChannel, int>{};
    for (final r in receipts) {
      byChannel[r.channel] = (byChannel[r.channel] ?? 0) + 1;
    }
    return TripPaymentsResponse(
      tripId: trip.id,
      currency: 'GHS',
      farePerSeat: trip.fare,
      totalCollected: (fare * receipts.length).toStringAsFixed(2),
      byChannel: [
        for (final MapEntry(key: channel, value: count) in byChannel.entries)
          ChannelTotalResponse(
            channel: channel,
            passengers: count,
            amount: (fare * count).toStringAsFixed(2),
          ),
      ],
      receipts: receipts,
    );
  });

  /// The typed references of [tripId]'s tickets not yet boarded, for
  /// tests (a driver only ever sees them on the passenger's phone).
  List<String> debugTicketReferences(String tripId) => [
    for (final trip in _trips)
      if (trip.id == tripId)
        for (final p in trip.passengers)
          if (p.boardedAt == null) p.ticketReference,
  ];

  // ---- online, offline and the boarding code --------------------------

  /// `PUT /drivers/me/availability` (driver_availability_service.py).
  Result<DriverAvailabilityResponse> setOnline(
    bool value,
    ApprovalStatus status,
  ) {
    if (value && status == ApprovalStatus.suspended) {
      return _fail(403, 'DRIVER_BLOCKED', 'Your driver account is blocked.');
    }
    if (value && status != ApprovalStatus.approved) {
      return _fail(
        403,
        'DRIVER_NOT_APPROVED',
        'You can go online once your account is approved.',
      );
    }
    if (!value && _workInHand()) {
      return _fail(
        409,
        'PASSENGERS_ON_BOARD',
        "You can't go offline during a trip or with passengers on board.",
      );
    }
    if (online != value) {
      online = value;
      onlineChangedAt = _now().toUtc();
    }
    return Ok(
      DriverAvailabilityResponse(online: online, changedAt: onlineChangedAt),
    );
  }

  bool _workInHand() => _trips.any(
    (t) =>
        const {
          TripStatus.boarding,
          TripStatus.inProgress,
          TripStatus.paused,
        }.contains(t.status) ||
        (!const {
              TripStatus.completed,
              TripStatus.cancelled,
            }.contains(t.status) &&
            t.passengers.any(
              (p) => p.boardedAt != null && p.alightedAt == null,
            )),
  );

  /// `GET /driver-trips/{id}/boarding-code` (boarding_service.py).
  Result<BoardingCodeResponse> boardingCode(String tripId) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    if (!online) {
      return _fail(
        409,
        'DRIVER_OFFLINE',
        'Go online to show your boarding code.',
      );
    }
    final now = _now().toUtc();
    final open =
        const {
          TripStatus.boarding,
          TripStatus.inProgress,
          TripStatus.paused,
        }.contains(trip.status) ||
        (trip.status == TripStatus.scheduled &&
            !now.isBefore(trip.departure.subtract(const Duration(hours: 1))));
    if (!open) {
      return _fail(
        409,
        'INVALID_STATE_TRANSITION',
        "Boarding isn't open for this trip.",
      );
    }
    final window = mockBoardingWindow(now);
    final ends = DateTime.fromMillisecondsSinceEpoch(
      (window + 1) * mockBoardingRotateSeconds * 1000,
      isUtc: true,
    );
    return Ok(
      BoardingCodeResponse(
        code: mockBoardingCode(trip.id, now),
        expiresAt: ends.add(const Duration(seconds: mockBoardingRotateSeconds)),
        refreshAfterSeconds: ends.difference(now).inSeconds.clamp(1, 1 << 30),
      ),
    );
  }

  // ---- answers --------------------------------------------------------

  Result<TripAnswerResponse> answerTrip(
    String tripId, {
    required bool accept,
    String? reason,
  }) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    if (!accept && trip.status != TripStatus.scheduled) {
      return _fail(409, 'INVALID_STATE_TRANSITION', 'The trip has started.');
    }
    if (!accept && (reason == null || reason.trim().length < 3)) {
      return _fail(422, 'VALIDATION_ERROR', 'Give a reason.');
    }
    trip
      ..answer = accept ? TripAnswer.accepted : TripAnswer.declined
      ..answeredAt = _now().toUtc()
      ..answerReason = reason;
    if (!accept) _trips.remove(trip);
    return Ok(
      TripAnswerResponse(
        tripId: trip.id,
        driverId: driverId,
        response: trip.answer!,
        respondedAt: trip.answeredAt,
        responseReason: reason,
        isActive: accept,
      ),
    );
  }

  /// Accepting adds the passengers to the manifest, as paying would.
  Result<BookingStatus> answerBooking(
    String tripId,
    String bookingId, {
    required bool accept,
    String? reason,
  }) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final index = _requests.indexWhere(
      (r) => r.bookingId == bookingId && r.trip.id == tripId,
    );
    if (index < 0) {
      return _fail(404, 'NOT_FOUND', 'Booking request not found.');
    }
    if (!accept && (reason == null || reason.trim().length < 3)) {
      return _fail(422, 'VALIDATION_ERROR', 'Give a reason.');
    }
    final request = _requests.removeAt(index);
    if (!accept) return const Ok(BookingStatus.cancelled);
    final trip = request.trip..answer = TripAnswer.accepted;
    for (final seat in request.seats) {
      trip.passengers.add(
        _Passenger(
          this,
          name: request.passengerName,
          phone: '+23324•••${1000 + _counter}',
          seat: seat,
          pickup: request.from,
          dropoff: request.to,
          reference: request.reference,
        ),
      );
    }
    return const Ok(BookingStatus.pending);
  }

  // ---- the trip -------------------------------------------------------

  Result<TripStateResponse> move(String tripId, TripStatus to) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    // start and end are idempotent for the same driver.
    if (trip.status == to &&
        (to == TripStatus.inProgress || to == TripStatus.completed)) {
      return Ok(trip.state());
    }
    if (!_allowed[trip.status]!.contains(to)) {
      return _fail(
        409,
        'INVALID_STATE_TRANSITION',
        'Cannot move a ${trip.status.name} trip to ${to.name}.',
      );
    }
    final now = _now().toUtc();
    if (to == TripStatus.inProgress) {
      trip
        ..answer = TripAnswer.accepted
        ..actualDeparture ??= now;
      // Driving a trip is being at work: the switch follows.
      if (!online) {
        online = true;
        onlineChangedAt = now;
      }
    }
    if (to == TripStatus.completed) {
      trip.actualArrival = now;
      final riders = trip.passengers.where((p) => p.boardedAt != null).length;
      if (riders > 0) {
        _earned.add(
          EarningsTripResponse(
            tripId: trip.id,
            routeName: trip.routeName,
            originStopName: trip.from,
            destinationStopName: trip.to,
            departureAt: trip.departure,
            passengers: riders,
            amount: (riders * double.parse(trip.fare) * _driverShare)
                .toStringAsFixed(2),
          ),
        );
      }
      for (final p in trip.passengers) {
        if (p.boardedAt != null) p.alightedAt ??= now;
        // Unanswered cash counts as received.
        if (p.cashStatus == CashStatus.due) p.cashStatus = CashStatus.received;
      }
    }
    trip.status = to;
    return Ok(trip.state());
  }

  Result<LiveLocationResponse> ping(
    String tripId,
    LocationPingRequest request,
  ) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    return Ok(
      LiveLocationResponse(
        tripId: trip.id,
        latitude: request.latitude,
        longitude: request.longitude,
        speedKmh: request.speedKmh,
        headingDegrees: request.headingDegrees,
        recordedAt: (request.recordedAt ?? _now()).toUtc(),
        isStale: false,
        tripStatus: trip.status,
      ),
    );
  }

  Result<TicketResponse> validate(
    String tripId,
    ValidateTicketRequest request,
  ) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    _Passenger? match;
    for (final trip in _trips) {
      for (final p in trip.passengers) {
        final byToken = request.qrToken != null && p.qrToken == request.qrToken;
        final byRef =
            request.ticketReference != null &&
            _normaliseRef(request.ticketReference!) == p.ticketReference;
        if (byToken || byRef) match = p;
      }
    }
    if (match == null) {
      return _fail(
        400,
        'TICKET_VALIDATION_FAILED',
        request.qrToken != null
            ? 'Invalid or tampered ticket code.'
            : 'Ticket not found.',
      );
    }
    final owner = _trips.firstWhere((t) => t.passengers.contains(match));
    if (owner.id != tripId) {
      return _fail(
        400,
        'TICKET_VALIDATION_FAILED',
        'This ticket is not for this trip.',
      );
    }
    if (match.boardedAt != null) {
      return _fail(
        409,
        'INVALID_STATE_TRANSITION',
        'This ticket has already been used to board.',
      );
    }
    match.boardedAt = _now().toUtc();
    return Ok(match.ticket(owner));
  }

  /// `POST /driver-trips/{id}/bookings/{id}/cash` (cash_service.py
  /// `record`): put right as often as needed until the trip ends.
  Result<CashAnswerResponse> recordCash(
    String tripId,
    String bookingId, {
    required bool received,
  }) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    final riders = trip.passengers.where((p) => p.bookingId == bookingId);
    if (riders.isEmpty) return _fail(404, 'NOT_FOUND', 'Booking not found.');
    final amount = riders.first.cashAmount;
    if (amount == null) {
      return _fail(
        409,
        'NOT_A_CASH_BOOKING',
        "This booking isn't paid in cash.",
      );
    }
    final wanted = received ? CashStatus.received : CashStatus.notReceived;
    if (riders.first.cashStatus != wanted) {
      if (trip.status == TripStatus.completed) {
        return _fail(
          409,
          'CASH_ALREADY_SETTLED',
          "This ride is over, so its cash can't be changed here.",
        );
      }
      if (trip.status == TripStatus.scheduled) {
        return _fail(
          409,
          'TRIP_NOT_BOARDING',
          'Cash can be confirmed once boarding has started.',
        );
      }
      for (final p in riders) {
        p.cashStatus = wanted;
      }
    }
    return Ok(
      CashAnswerResponse(
        bookingId: bookingId,
        amount: amount,
        received: received,
      ),
    );
  }

  Result<AlightResponse> alight(String tripId, String bookingPassengerId) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    final passenger = trip.passengers
        .where((p) => p.id == bookingPassengerId)
        .firstOrNull;
    if (passenger == null) {
      return _fail(404, 'NOT_FOUND', 'Passenger not found.');
    }
    if (passenger.boardedAt == null) {
      return _fail(
        409,
        'INVALID_STATE_TRANSITION',
        'This passenger has not boarded.',
      );
    }
    passenger.alightedAt ??= _now().toUtc();
    final everyoneOff = trip.passengers
        .where((p) => p.reference == passenger.reference)
        .every((p) => p.alightedAt != null);
    return Ok(
      AlightResponse(
        bookingPassengerId: passenger.id,
        bookingId: passenger.bookingId,
        alightedAt: passenger.alightedAt,
        alightedHow: AlightedHow.driver,
        bookingStatus: everyoneOff
            ? BookingStatus.completed
            : BookingStatus.confirmed,
      ),
    );
  }

  /// `POST .../passengers/{id}/no-show` (no_show_service.py). The mock has
  /// no other vehicle: they wait for the next one.
  Result<NoShowResponse> noShow(String tripId, String bookingPassengerId) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final trip = found.valueOrNull!;
    final passenger = [
      ...trip.passengers,
      ...trip.missed,
    ].where((p) => p.id == bookingPassengerId).firstOrNull;
    if (passenger == null) {
      return _fail(404, 'NOT_FOUND', 'Passenger not found.');
    }
    if (trip.status != TripStatus.inProgress &&
        trip.status != TripStatus.paused) {
      return _fail(409, 'TRIP_NOT_ON_THE_ROAD', 'The trip is not on the road.');
    }
    if (passenger.boardedAt != null) {
      return _fail(409, 'PASSENGER_BOARDED', 'This passenger is on board.');
    }
    if (trip.passengers.contains(passenger)) {
      final others = trip.passengers.where(
        (p) => p.bookingId == passenger.bookingId && p != passenger,
      );
      final cash = passenger.cashStatus;
      if (others.isEmpty && cash == CashStatus.received) {
        return _fail(
          409,
          'CASH_ALREADY_RECEIVED',
          "You said you received this booking's cash, so someone was there.",
        );
      }
      trip.passengers.remove(passenger);
      trip.missed.add(passenger);
      // Only those who came pay.
      if (cash != null && cash != CashStatus.received) {
        final all = double.parse(passenger.cashAmount!);
        for (final p in others) {
          p.cashAmount = (all * others.length / (others.length + 1))
              .toStringAsFixed(2);
        }
      }
    }
    return Ok(
      NoShowResponse(
        bookingPassengerId: passenger.id,
        bookingId: passenger.bookingId,
        bookingStatus: BookingStatus.confirmed,
        movedToNextVehicle: false,
        awaitingNextVehicle: true,
      ),
    );
  }

  /// `POST .../bookings/{id}/passenger-rating` (rating_service.py).
  Result<void> ratePassenger(String tripId, String bookingId) {
    final found = _assigned(tripId);
    if (found case Err(:final failure)) return Err(failure);
    final riders = found.valueOrNull!.passengers.where(
      (p) => p.bookingId == bookingId,
    );
    if (riders.isEmpty) return _fail(404, 'NOT_FOUND', 'Booking not found.');
    if (riders.any((p) => p.alightedAt == null)) {
      return _fail(409, 'BOOKING_NOT_COMPLETED', 'The ride is not over.');
    }
    if (riders.any((p) => p.rated)) {
      return _fail(409, 'ALREADY_RATED', 'You already rated this booking.');
    }
    for (final p in riders) {
      p.rated = true;
    }
    return const Ok(null);
  }

  /// `GET /trips/{id}` (public) for one of this driver's trips: the route
  /// with its stops in order, origin first, as the backend sends it. Null
  /// when the trip isn't one of them.
  Result<TripDetailResponse>? tripDetail(String tripId) {
    final trip = _trips.where((t) => t.id == tripId).firstOrNull;
    return trip == null ? null : Ok(trip.detail());
  }

  /// Where the driver world's stops are, by name.
  static const Map<String, (double, double)> _stopAt = {
    'Kaneshie Station': (5.5667, -0.2333),
    'Mallam Junction': (5.5700, -0.2830),
    'Weija Junction': (5.5560, -0.3360),
    'Kasoa Toll Booth': (5.5330, -0.4160),
    'Madina Zongo Junction': (5.6731, -0.1661),
    'Atomic Junction': (5.6610, -0.1780),
    'Legon Junction': (5.6508, -0.1870),
    'Accra Central (Circle)': (5.5713, -0.2069),
  };

  // ---- helpers --------------------------------------------------------

  Result<_Trip> _assigned(String tripId) {
    final trip = _trips.where((t) => t.id == tripId).firstOrNull;
    if (trip == null) {
      // The backend answers 403 for a trip that isn't yours.
      return _fail(
        403,
        'FORBIDDEN',
        'You are not the assigned driver for this trip.',
      );
    }
    return Ok(trip);
  }

  static Result<T> _fail<T>(int status, String code, String message) => Err(
    AppFailure.fromResponse(
      statusCode: status,
      body: {
        'error': {
          'code': code,
          'message': message,
          'details': const <String, Object?>{},
          'request_id': 'mock-driver',
        },
      },
    ),
  );

  String _id() {
    final n = (++_counter).toRadixString(16).padLeft(12, '0');
    return 'd0000000-0000-4000-8000-$n';
  }

  static String _normaliseRef(String raw) {
    final bare = raw.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    return 'TKT-${bare.startsWith('TKT') ? bare.substring(3) : bare}';
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  static Paginated<T> _page<T>(List<T> all, int limit, int offset) => Paginated(
    items: all.skip(offset).take(limit).toList(),
    total: all.length,
    limit: limit,
    offset: offset,
  );

  void _seed() {
    final now = _now();
    final morning = _Trip(
      this,
      routeName: 'Kaneshie – Kasoa',
      from: 'Kaneshie Station',
      to: 'Kasoa Toll Booth',
      via: const ['Mallam Junction', 'Weija Junction'],
      departure: now.subtract(const Duration(hours: 3)),
      fare: '12.00',
      status: TripStatus.completed,
      answer: TripAnswer.accepted,
    );
    final next = _Trip(
      this,
      routeName: 'Madina – Accra Central',
      from: 'Madina Zongo Junction',
      to: 'Accra Central (Circle)',
      via: const ['Atomic Junction', 'Legon Junction'],
      departure: now.add(const Duration(minutes: 20)),
      fare: '14.00',
      status: TripStatus.scheduled,
      answer: TripAnswer.accepted,
    );
    final evening = _Trip(
      this,
      routeName: 'Accra Central – Madina',
      from: 'Accra Central (Circle)',
      to: 'Madina Zongo Junction',
      via: const ['Legon Junction', 'Atomic Junction'],
      departure: now.add(const Duration(hours: 5)),
      fare: '14.00',
      status: TripStatus.scheduled,
      answer: TripAnswer.pending,
    );
    _trips.addAll([morning, next, evening]);
    const riders = [
      ('Ama Owusu', '3', 'Madina Zongo Junction', 'Accra Central (Circle)'),
      ('Kwabena Asante', '4', 'Madina Zongo Junction', 'Legon Junction'),
      ('Efua Mensah', '7', 'Atomic Junction', 'Accra Central (Circle)'),
      ('Yaw Darko', '8', 'Atomic Junction', 'Accra Central (Circle)'),
    ];
    for (final (name, seat, pickup, dropoff) in riders) {
      next.passengers.add(
        _Passenger(
          this,
          name: name,
          phone: '+23324•••${4000 + _counter}',
          seat: seat,
          pickup: pickup,
          dropoff: dropoff,
          reference: 'TSK-${7000 + _counter}',
        ),
      );
    }
    // One of them pays the driver in cash: the fare and TroSky's fee.
    next.passengers.last
      ..cashAmount = '14.50'
      ..cashStatus = CashStatus.due;
    for (final (i, name) in [
      'Akua Boadu',
      'Kojo Amoah',
      'Abena Ofori',
    ].indexed) {
      morning.passengers.add(
        _Passenger(
            this,
            name: name,
            phone: '+23320•••${5000 + i}',
            seat: '${i + 1}',
            pickup: morning.from,
            dropoff: morning.to,
            reference: 'TSK-${6000 + i}',
          )
          ..boardedAt = morning.departure
          ..alightedAt = morning.departure.add(const Duration(minutes: 50)),
      );
    }
    morning
      ..actualDeparture = morning.departure
      ..actualArrival = morning.departure.add(const Duration(minutes: 55));
    _earned.add(
      EarningsTripResponse(
        tripId: morning.id,
        routeName: morning.routeName,
        originStopName: morning.from,
        destinationStopName: morning.to,
        departureAt: morning.departure,
        passengers: 3,
        amount: (3 * 12 * _driverShare).toStringAsFixed(2),
      ),
    );
    const pastRiders = [
      'Ama Owusu',
      'Kwabena Asante',
      'Efua Mensah',
      'Yaw Darko',
      'Akua Boadu',
      'Kojo Amoah',
      'Abena Ofori',
      'Kwame Osei',
      'Esi Quaye',
      'Kofi Badu',
    ];
    // Past trips, one a day: they have receipts and earned money.
    for (var d = 1; d <= 24; d++) {
      final count = 6 + d % 5;
      final trip = _Trip(
        this,
        routeName: 'Madina – Accra Central',
        from: 'Madina Zongo Junction',
        to: 'Accra Central (Circle)',
        via: const ['Atomic Junction', 'Legon Junction'],
        departure: now.subtract(Duration(days: d, hours: 2)),
        fare: '14.00',
        status: TripStatus.completed,
        answer: TripAnswer.accepted,
      );
      for (var i = 0; i < count; i++) {
        trip.passengers.add(
          _Passenger(
              this,
              name: pastRiders[i],
              phone: '+23320•••${5100 + i}',
              seat: '${i + 1}',
              pickup: trip.from,
              dropoff: trip.to,
              reference: 'TSK-${5000 + d * 20 + i}',
            )
            ..boardedAt = trip.departure
            ..alightedAt = trip.departure.add(const Duration(minutes: 50)),
        );
      }
      trip
        ..actualDeparture = trip.departure
        ..actualArrival = trip.departure.add(const Duration(minutes: 55));
      _trips.add(trip);
      _earned.add(
        EarningsTripResponse(
          tripId: trip.id,
          routeName: trip.routeName,
          originStopName: trip.from,
          destinationStopName: trip.to,
          departureAt: trip.departure,
          passengers: count,
          amount: (count * 14 * _driverShare).toStringAsFixed(2),
        ),
      );
    }
    _trips.addAll([
      _Trip(
        this,
        routeName: 'Accra Central – Madina',
        from: 'Accra Central (Circle)',
        to: 'Madina Zongo Junction',
        via: const ['Legon Junction', 'Atomic Junction'],
        departure: now.subtract(const Duration(days: 2, hours: 5)),
        fare: '14.00',
        status: TripStatus.cancelled,
        answer: TripAnswer.accepted,
      ),
      for (var d = 1; d <= 3; d++)
        _Trip(
          this,
          routeName: 'Madina – Accra Central',
          from: 'Madina Zongo Junction',
          to: 'Accra Central (Circle)',
          via: const ['Atomic Junction', 'Legon Junction'],
          departure: DateTime(now.year, now.month, now.day + d, 6, 30),
          fare: '14.00',
          status: TripStatus.scheduled,
          answer: TripAnswer.accepted,
        ),
    ]);
    _requests.add(
      _Request(
        bookingId: _id(),
        offerId: _id(),
        reference: 'TSK-${8000 + _counter}',
        trip: next,
        passengerName: 'Adwoa Nyarko',
        seats: const ['10', '11'],
        from: 'Atomic Junction',
        to: 'Accra Central (Circle)',
        expiresAt: now.add(const Duration(seconds: 120)),
      ),
    );
  }
}

class _Trip {
  _Trip(
    MockDriverWorld world, {
    required this.routeName,
    required this.from,
    required this.to,
    required this.via,
    required this.departure,
    required this.fare,
    required this.status,
    this.answer,
  }) : id = world._id(),
       routeId = world._id(),
       vehicleId = world._id(),
       createdAt = departure.subtract(const Duration(days: 1)).toUtc();

  final String id;
  final String routeId;
  final String vehicleId;
  final String routeName;
  final String from;
  final String to;

  /// The stops between [from] and [to], in order.
  final List<String> via;
  final DateTime departure;
  final String fare;
  final DateTime createdAt;
  TripStatus status;
  TripAnswer? answer;
  DateTime? answeredAt;
  String? answerReason;
  DateTime? actualDeparture;
  DateTime? actualArrival;
  final List<_Passenger> passengers = [];

  /// Not there when the vehicle came.
  final List<_Passenger> missed = [];

  static const int seats = 14;

  DriverTripSummary summary() => DriverTripSummary(
    tripId: id,
    routeId: routeId,
    routeName: routeName,
    originStopName: from,
    destinationStopName: to,
    scheduledDepartureAt: departure.toUtc(),
    scheduledArrivalAt: departure.add(const Duration(minutes: 55)).toUtc(),
    status: status,
    vehicleId: vehicleId,
    vehicleRegistrationNumber: 'GT 4821-24',
    seatsTotal: seats,
    seatsBooked: passengers.length,
    boardedCount: passengers.where((p) => p.boardedAt != null).length,
    driverResponse: answer,
  );

  TripStateResponse state() => TripStateResponse(
    id: id,
    routeId: routeId,
    scheduledDepartureAt: departure.toUtc(),
    scheduledArrivalAt: departure.add(const Duration(minutes: 55)).toUtc(),
    actualDepartureAt: actualDeparture?.toUtc(),
    actualArrivalAt: actualArrival?.toUtc(),
    status: status,
    fareAmount: fare,
    createdAt: createdAt,
  );

  TripDetailResponse detail() {
    final stops = [
      for (final (i, name) in [from, ...via, to].indexed)
        StopResponse(
          id: '$id-s$i',
          name: name,
          latitude: MockDriverWorld._stopAt[name]!.$1,
          longitude: MockDriverWorld._stopAt[name]!.$2,
        ),
    ];
    return TripDetailResponse(
      id: id,
      routeId: routeId,
      scheduledDepartureAt: departure.toUtc(),
      scheduledArrivalAt: departure.add(const Duration(minutes: 55)).toUtc(),
      status: status,
      fareAmount: fare,
      routeName: routeName,
      originStopId: stops.first.id,
      originStopName: from,
      destinationStopId: stops.last.id,
      destinationStopName: to,
      ridersCount: passengers.length,
      seatsTotal: seats,
      availableSeats: seats - passengers.length,
      stops: stops,
    );
  }
}

class _Passenger {
  _Passenger(
    MockDriverWorld world, {
    required this.name,
    required this.phone,
    required this.seat,
    required this.pickup,
    required this.dropoff,
    required this.reference,
  }) : id = world._id(),
       bookingId = world._id(),
       ticketId = world._id(),
       seatId = world._id(),
       issuedAt = world._now().toUtc() {
    final code = ticketId.substring(ticketId.length - 8).toUpperCase();
    ticketReference = 'TKT-$code';
    // Fake, unsigned: only the mock accepts it.
    qrToken = 'mock-qr.$ticketId';
  }

  final String id;
  final String bookingId;
  final String ticketId;
  final String seatId;
  final String name;
  final String phone;
  final String seat;
  final String pickup;
  final String dropoff;
  final String reference;
  final DateTime issuedAt;
  late final String ticketReference;
  late final String qrToken;
  DateTime? boardedAt;
  DateTime? alightedAt;
  bool rated = false;

  /// Null: paid in the app.
  String? cashAmount;
  CashStatus? cashStatus;

  ManifestEntryResponse entry() => ManifestEntryResponse(
    ticketId: ticketId,
    bookingPassengerId: id,
    bookingReference: reference,
    seatId: seatId,
    seatLabel: seat,
    passengerFullName: name,
    phoneNumber: phone,
    pickupStopName: pickup,
    dropoffStopName: dropoff,
    boarded: boardedAt != null,
    boardedAt: boardedAt,
    alightedAt: alightedAt,
    bookingId: bookingId,
    canRate: alightedAt != null && !rated,
    cashAmount: cashAmount,
    cashStatus: cashStatus,
  );

  TicketResponse ticket(_Trip trip) => TicketResponse(
    id: ticketId,
    ticketReference: ticketReference,
    bookingId: bookingId,
    bookingPassengerId: id,
    tripId: trip.id,
    status: TicketStatus.validated,
    issuedAt: issuedAt,
    expiresAt: trip.departure.add(const Duration(hours: 6)).toUtc(),
    validatedAt: boardedAt,
    qrToken: qrToken,
  );
}

class _Request {
  _Request({
    required this.bookingId,
    required this.offerId,
    required this.reference,
    required this.trip,
    required this.passengerName,
    required this.seats,
    required this.from,
    required this.to,
    required this.expiresAt,
  });

  final String bookingId;
  final String offerId;
  final String reference;
  final _Trip trip;
  final String passengerName;
  final List<String> seats;
  final String from;
  final String to;
  final DateTime expiresAt;

  BookingRequestResponse response(DateTime now) {
    final fare = double.parse(trip.fare) * seats.length;
    return BookingRequestResponse(
      offerId: offerId,
      bookingId: bookingId,
      bookingReference: reference,
      tripId: trip.id,
      tripDepartureAt: trip.departure.toUtc(),
      expiresAt: expiresAt.toUtc(),
      secondsLeft: expiresAt.difference(now).inSeconds.clamp(0, 1 << 30),
      passengerCount: seats.length,
      passengerName: passengerName,
      seatNumbers: seats,
      originStopName: from,
      destinationStopName: to,
      fareAmount: fare.toStringAsFixed(2),
      attempt: 1,
      driverEarning: (fare * _driverShare).toStringAsFixed(2),
      distanceKm: '9.40',
      durationMinutes: 35,
      passengerRating: '4.80',
      passengerRatingCount: 12,
    );
  }
}
