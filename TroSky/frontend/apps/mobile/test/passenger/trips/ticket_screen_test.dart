// The ticket screen itself (P-10): the QR, the seat's number, and what it
// does without a connection (decision 64).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/keep_awake.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/trips/application/ticket_providers.dart';
import 'package:mobile/passenger/trips/domain/ticket_args.dart';
import 'package:mobile/passenger/trips/presentation/ticket_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../boarding/boarding_helpers.dart';

TicketResponse _ticket(
  String id,
  String passengerId, {
  TicketStatus status = TicketStatus.issued,
}) => TicketResponse(
  id: id,
  ticketReference: 'TRO-$id',
  bookingId: 'b1',
  bookingPassengerId: passengerId,
  tripId: 't1',
  status: status,
  issuedAt: DateTime.utc(2026, 12, 22, 7),
  expiresAt: DateTime.utc(2099),
  qrToken: 'token-$id',
);

final _booking = BookingResponse(
  id: 'b1',
  bookingReference: 'TS-1',
  tripId: 't1',
  passengerCount: 2,
  status: BookingStatus.confirmed,
  fareAmount: '28.00',
  platformFee: '1.00',
  totalAmount: '29.00',
  createdAt: DateTime.utc(2026, 12, 22, 6),
  // The tickets come in the other order.
  passengers: const [
    BookingPassengerResponse(id: 'p2', seatId: 's2', fullName: 'Kofi Boateng'),
    BookingPassengerResponse(id: 'p1', seatId: 's1', fullName: 'Ama Mensah'),
  ],
);

TripSeatResponse _seat(String id, String number) => TripSeatResponse(
  id: id,
  seatNumber: number,
  rowNumber: 1,
  columnNumber: 1,
  seatType: SeatType.standard,
  isAvailable: false,
);

class _Tickets implements TicketRepository {
  AppFailure? failure;
  List<TicketResponse> tickets = [_ticket('1', 'p1'), _ticket('2', 'p2')];
  int calls = 0;

  @override
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId) async {
    calls++;
    final f = failure;
    return f == null ? Ok(tickets) : Err(f);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Routes implements RouteRepository {
  AppFailure? failure;

  @override
  Future<Result<TripSeatsResponse>> tripSeats(
    String tripId, {
    String? originStopId,
    String? destinationStopId,
  }) async {
    final f = failure;
    return f != null
        ? Err(f)
        : Ok(
            TripSeatsResponse(
              tripId: tripId,
              vehicleId: 'v1',
              totalSeats: 2,
              availableSeats: 0,
              seats: [_seat('s1', 'A1'), _seat('s2', 'A2')],
            ),
          );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tel implements TelemetryService {
  final names = <String>[];
  @override
  void emit(TelemetryEvent event) => names.add(event.name);
}

class _SignedOut extends SessionController {
  @override
  Future<SessionState> build() async => const SessionUnauthenticated();
}

void main() {
  late _Tickets tickets;
  late _Routes routes;
  late MemoryTicketCache cache;
  late _Tel telemetry;

  setUp(() {
    tickets = _Tickets();
    routes = _Routes();
    cache = MemoryTicketCache();
    telemetry = _Tel();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          ticketRepositoryProvider.overrideWithValue(tickets),
          routeRepositoryProvider.overrideWithValue(routes),
          ticketCacheProvider.overrideWithValue(cache),
          telemetryProvider.overrideWithValue(telemetry),
          keepScreenOnProvider.overrideWithValue((_) async {}),
          sessionControllerProvider.overrideWith(_SignedOut.new),
        ],
        child: MaterialApp(
          theme: TroskyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TicketScreen(args: TicketArgs(booking: _booking)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const offline = 'Showing last synced ticket';

  testWidgets("each ticket has its own passenger's name and seat number", (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('A1'), findsOneWidget);
    expect(find.text(offline), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-390, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kofi Boateng'), findsOneWidget);
    expect(find.text('A2'), findsOneWidget);
  });

  testWidgets('opened again offline: the QR and the seat number are there, '
      'and it says they are the last synced ones', (tester) async {
    await open(tester);
    tickets.failure = const NetworkFailure();
    routes.failure = const NetworkFailure();
    await open(tester);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('A1'), findsOneWidget);
    expect(find.text(offline), findsOneWidget);

    // Still offline: tried again, reported once.
    await tester.pump(ticketRetryEvery);
    await tester.pumpAndSettle();
    expect(telemetry.names.where((n) => n == 'ticket_fetch_failed'), [
      'ticket_fetch_failed',
    ]);

    // Back online: the server's answer replaces it by itself.
    tickets
      ..failure = null
      ..tickets = [_ticket('1', 'p1', status: TicketStatus.validated)];
    await tester.pump(ticketRetryEvery);
    await tester.pumpAndSettle();
    expect(find.text(offline), findsNothing);
    final calls = tickets.calls;
    await tester.pump(ticketRetryEvery * 3);
    expect(tickets.calls, calls);
  });

  testWidgets('the seat map fails first: a dash, never the id, then the '
      'number once it loads', (tester) async {
    routes.failure = const TimeoutFailure();
    await open(tester);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('s1'), findsNothing);
    routes.failure = null;
    await tester.pump(ticketRetryEvery);
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
  });

  testWidgets('nothing saved and no connection: says so, and Retry works', (
    tester,
  ) async {
    tickets.failure = const NetworkFailure();
    await open(tester);
    expect(find.byType(QrImageView), findsNothing);
    tickets.failure = null;
    await tester.tap(find.byType(TroskyButton));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
