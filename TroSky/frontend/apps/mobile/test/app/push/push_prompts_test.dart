import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/push/notification_primer.dart';
import 'package:mobile/app/push/push_messaging.dart';
import 'package:mobile/app/push/push_service.dart';
import 'package:mobile/passenger/booking/presentation/payment_screen.dart';
import 'package:mobile/passenger/seats/presentation/seat_selection_screen.dart';
import 'package:trosky_api/trosky_api.dart';

import '../../driver/driver_screens_test.dart' show openDriverHome, settle;
import '../../passenger/booking/payment_helpers.dart';

/// Where the app asks for notifications, now that sign-in doesn't
/// (decision 55): Payment for a new request, and the driver app.
class _Messaging implements PushMessaging {
  int prompts = 0;

  @override
  Future<void> start() async {}
  @override
  Future<bool> requestPermission() async {
    prompts++;
    return false;
  }

  @override
  Future<bool> permitted() async => false;
  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
  @override
  Stream<String?> get openedLinks => const Stream.empty();
  @override
  Future<String?> launchLink() async => null;
  @override
  Stream<void> get foregroundMessages => const Stream.empty();
  @override
  Future<void> deleteToken() async {}
}

class _Ids implements PushDeviceIdStore {
  @override
  Future<String> deviceId() async => 'install-1';
}

class _Store implements NotificationPrimerStore {
  bool shown = false;
  @override
  Future<bool> seen() async => shown;
  @override
  Future<void> markSeen() async => shown = true;
}

void main() {
  late _Messaging messaging;
  late List<Object> overrides;
  final primer = find.byKey(const Key('notificationPrimer'));

  setUp(() {
    messaging = _Messaging();
    overrides = [
      pushServiceProvider.overrideWithValue(
        PushService(
          messaging: messaging,
          devices: MockDeviceRepository.new,
          ids: _Ids(),
          onOpen: (_) {},
          onForeground: () {},
        ),
      ),
      notificationPrimerStoreProvider.overrideWithValue(_Store()),
    ];
  });

  testWidgets('a new seat request shows the primer, not the system prompt', (
    tester,
  ) async {
    await reserve(tester, overrides: overrides);
    await tester.pumpAndSettle();
    expect(primer, findsOneWidget);
    expect(messaging.prompts, 0);
  });

  testWidgets('the hold runs out with the primer open: both close, back to '
      'the seat map', (tester) async {
    final (world, booking) = await reserve(tester, overrides: overrides);
    await tester.pumpAndSettle();
    expect(primer, findsOneWidget);
    world.backend.acceptBooking(booking.id);
    await nextPoll(tester, world);
    world.now = world.now.add(MockBackend.seatHold);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(primer, findsNothing);
    expect(find.byType(PaymentScreen), findsNothing);
    expect(find.byType(SeatSelectionScreen), findsOneWidget);
  });

  testWidgets('the driver app shows the system prompt when it opens', (
    tester,
  ) async {
    await openDriverHome(tester, overrides: overrides);
    await settle(tester);
    expect(messaging.prompts, 1);
    expect(primer, findsNothing);
  });
}
