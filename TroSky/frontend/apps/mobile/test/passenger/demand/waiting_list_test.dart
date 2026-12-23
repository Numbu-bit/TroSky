import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/demand/presentation/route_request_screen.dart';
import 'package:mobile/passenger/demand/presentation/waiting_list_cards.dart';
import 'package:mobile/passenger/search/domain/journey.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'demand_helpers.dart';

const _circle = SearchStop(id: 'circle', name: 'Circle');
const _madina = StopOrigin(SearchStop(id: 'madina', name: 'Madina'));

void main() {
  late FakeDemand demand;
  var searchedAgain = 0;
  var pickupAsked = 0;

  setUp(() {
    demand = FakeDemand();
    searchedAgain = 0;
    pickupAsked = 0;
  });

  Widget offer({
    SearchOrigin origin = _madina,
    SearchWhen when = const SearchWhen.now(),
    int passengers = 1,
  }) => Scaffold(
    body: WaitingListOffer(
      search: JourneySearch(
        origin: origin,
        destination: _circle,
        when: when,
        passengers: passengers,
      ),
      onChoosePickup: () => pickupAsked++,
      onSeatsFree: () => searchedAgain++,
    ),
  );

  Future<void> join(WidgetTester tester) async {
    await tester.tap(find.text('Join the waiting list'));
    await tester.pumpAndSettle();
  }

  testWidgets('joining sends the searched ride and then shows the place', (
    tester,
  ) async {
    await pumpDemand(
      tester,
      demand,
      offer(
        when: SearchWhen.at(DateTime.utc(2026, 12, 23, 14, 30)),
        passengers: 2,
      ),
    );
    expect(find.textContaining("We can't hold them"), findsOneWidget);
    await join(tester);

    final sent = demand.joins.single;
    expect(sent.originStopId, 'madina');
    expect(sent.destinationStopId, 'circle');
    expect(sent.travelDate, '2026-12-23');
    expect(sent.departureAfter, '14:30');
    expect(sent.seats, 2);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('2 people are ahead of you.'), findsOneWidget);
    expect(find.text('Join the waiting list'), findsNothing);
  });

  testWidgets('a search for now waits from now, today', (tester) async {
    await pumpDemand(tester, demand, offer());
    await join(tester);
    expect(demand.joins.single.travelDate, '2026-12-23');
    expect(demand.joins.single.departureAfter, isNull);
  });

  testWidgets('from the current position it asks for a stop first', (
    tester,
  ) async {
    await pumpDemand(
      tester,
      demand,
      offer(origin: const CurrentLocationOrigin()),
    );
    expect(find.text('Join the waiting list'), findsNothing);
    await tester.tap(find.text('Choose a pickup stop'));
    expect(pickupAsked, 1);
  });

  testWidgets('no route: offers to ask for it, with both places filled in', (
    tester,
  ) async {
    demand.failure = const ConflictFailure(code: 'NO_ROUTE', message: '');
    final opened = await pumpDemand(tester, demand, offer());
    await join(tester);
    await tester.tap(find.text('Ask for this route'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteRequestScreen), findsOneWidget);
    expect(opened.routeRequest!.origin, 'Madina');
    expect(opened.routeRequest!.destination, 'Circle');
  });

  testWidgets('seats free after all: says so and searches again', (
    tester,
  ) async {
    demand.failure = const ConflictFailure(
      code: 'SEATS_AVAILABLE',
      message: '',
    );
    await pumpDemand(tester, demand, offer());
    await join(tester);
    expect(searchedAgain, 1);
    expect(find.textContaining('A vehicle has free seats.'), findsOneWidget);
  });

  testWidgets('on too many lists: says what to do', (tester) async {
    demand.failure = const ConflictFailure(
      code: 'WAITING_LIST_LIMIT',
      message: '',
    );
    await pumpDemand(tester, demand, offer());
    await join(tester);
    expect(find.textContaining('Leave one in Trips first.'), findsOneWidget);
    expect(searchedAgain, 0);
  });

  testWidgets('their turn: Book now searches that ride again', (tester) async {
    demand.waiting = [
      waitingEntry(
        seats: 3,
        status: WaitingStatus.offered,
        offeredUntil: DateTime.utc(2026, 12, 23, 9, 10),
      ),
    ];
    final opened = await pumpDemand(
      tester,
      demand,
      const Scaffold(body: WaitingListSection()),
    );
    expect(find.text('Seat free'), findsOneWidget);
    expect(find.textContaining("It's your turn until"), findsOneWidget);
    await tester.tap(find.text('Book now'));
    await tester.pumpAndSettle();
    final search = opened.search!;
    expect(search.originStopId, 'madina');
    expect(search.destinationStopId, 'circle');
    expect(search.travelDate, DateTime(2026, 12, 23));
    expect(search.passengers, 3);
  });

  testWidgets('a turn that has passed is shown as waiting', (tester) async {
    demand.waiting = [
      waitingEntry(
        status: WaitingStatus.offered,
        offeredUntil: DateTime.utc(2026, 12, 23, 8, 59),
      ),
    ];
    await pumpDemand(
      tester,
      demand,
      const Scaffold(body: WaitingListSection()),
    );
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Book now'), findsNothing);
  });

  testWidgets('leaving asks first', (tester) async {
    demand.waiting = [waitingEntry()];
    await pumpDemand(
      tester,
      demand,
      const Scaffold(body: WaitingListSection()),
    );
    await tester.tap(find.text('Leave the list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep my place'));
    await tester.pumpAndSettle();
    expect(demand.left, isEmpty);

    await tester.tap(find.text('Leave the list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave the list').last);
    await tester.pumpAndSettle();
    expect(demand.left, ['entry-1']);
    expect(find.byType(WaitingEntryCard), findsNothing);
  });
}
