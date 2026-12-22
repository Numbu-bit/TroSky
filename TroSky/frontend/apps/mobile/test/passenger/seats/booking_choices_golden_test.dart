@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:trosky_api/trosky_api.dart';

import '../search/search_helpers.dart';
import 'seat_helpers.dart';

/// The states of decision 62 at the design frame, 390 x 844: how many
/// passengers, a short ride's seats, who is travelling.
Future<void> _golden(WidgetTester tester, String name) async {
  debugDisableShadows = false;
  try {
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(TroskyMobileApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  const frame = Size(390, 844);

  testWidgets('how many passengers', (tester) async {
    await openSearch(tester, world: morning(), size: frame);
    await tapPill(tester, '1 passenger');
    await _golden(tester, 'passengers_sheet_390');
  });

  testWidgets("a short ride: the long rides' seats are faded", (tester) async {
    final world = morning();
    final routes = await openLiveSeats(tester, world, p7Seats(), size: frame);
    routes.seatMaps['t1'] = seatMap('t1', [
      for (final s in p7Seats(taken: {'2', '6'}))
        s.copyWith(isSelectable: s.isAvailable && s.rowNumber <= 2),
    ]).copyWith(passengerZone: SeatZone.front);
    await nextRefresh(tester, world);
    await tapSeat(tester, '4');
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    await _golden(tester, 'seat_selection_zone_390');
  });

  testWidgets('who is travelling', (tester) async {
    await openSeats(tester, world: morning(), size: frame);
    await tapSeat(tester, '1');
    await tapSeat(tester, '4');
    await tester.tap(find.text('Riders'));
    await tester.pumpAndSettle();
    await _golden(tester, 'riders_sheet_390');
  });
}
