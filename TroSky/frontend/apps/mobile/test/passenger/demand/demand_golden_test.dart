@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/demand/presentation/route_request_screen.dart';
import 'package:mobile/passenger/demand/presentation/waiting_list_cards.dart';
import 'package:mobile/passenger/search/domain/journey.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import 'demand_helpers.dart';

/// The waiting list cards and Ask for a route (derived, decision 98).
Future<void> _golden(WidgetTester tester, String name) async {
  debugDisableShadows = false;
  try {
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/$name.png'),
    );
  } finally {
    debugDisableShadows = true;
  }
}

Widget _page(Widget child) => Scaffold(
  backgroundColor: TroskyColors.background,
  body: SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      child: child,
    ),
  ),
);

void main() {
  testWidgets('No seat: the offer to wait', (tester) async {
    await pumpDemand(
      tester,
      FakeDemand(),
      _page(
        WaitingListOffer(
          search: const JourneySearch(
            origin: StopOrigin(SearchStop(id: 'madina', name: 'Madina')),
            destination: SearchStop(id: 'circle', name: 'Circle'),
          ),
          onChoosePickup: () {},
          onSeatsFree: () {},
        ),
      ),
      size: const Size(390, 240),
    );
    await _golden(tester, 'waiting_offer_390');
  });

  testWidgets('Trips: a place in the queue', (tester) async {
    await pumpDemand(
      tester,
      FakeDemand()..waiting = [waitingEntry()],
      _page(const WaitingListSection()),
      size: const Size(390, 240),
    );
    await _golden(tester, 'waiting_place_390');
  });

  testWidgets('Trips: their turn', (tester) async {
    await pumpDemand(
      tester,
      FakeDemand()
        ..waiting = [
          waitingEntry(
            status: WaitingStatus.offered,
            // Local, as the card shows the phone's time.
            offeredUntil: DateTime(2026, 12, 24, 9, 10),
          ),
        ],
      _page(const WaitingListSection()),
      size: const Size(390, 300),
    );
    await _golden(tester, 'waiting_offered_390');
  });

  testWidgets('Ask for a route, with earlier requests', (tester) async {
    await pumpDemand(
      tester,
      FakeDemand()
        ..asked = [
          routeRequest(),
          routeRequest(to: 'Akosombo', status: RouteRequestStatus.added),
        ],
      const RouteRequestScreen(args: RouteRequestArgs(origin: 'Madina')),
    );
    await _golden(tester, 'route_request_390');
  });
}
