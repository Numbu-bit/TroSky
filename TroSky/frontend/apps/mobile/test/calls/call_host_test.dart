import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/calls/application/call_controller.dart';
import 'package:mobile/calls/data/call_alert.dart';
import 'package:mobile/calls/data/call_device.dart';
import 'package:mobile/calls/data/call_engine.dart';
import 'package:mobile/calls/data/call_line.dart';
import 'package:mobile/calls/presentation/call_host.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../helpers/fakes.dart';
import 'call_helpers.dart';

class CallWorld {
  final server = FakeCalls();
  final line = FakeLine();
  final alert = FakeCallAlert();
  final device = FakeDevice();
  final sound = FakeEngine();
  late final ProviderContainer container = ProviderContainer(
    overrides: [
      callRepositoryProvider.overrideWithValue(server),
      callLineProvider.overrideWithValue(line),
      callAlertProvider.overrideWithValue(alert),
      callDeviceProvider.overrideWithValue(device),
      callEngineProvider.overrideWithValue(() => sound),
      clockProvider.overrideWithValue(
        () => callStart.add(const Duration(seconds: 47)),
      ),
      appModeStoreProvider.overrideWithValue(InMemoryAppModeStore()),
      sessionControllerProvider.overrideWith(
        () => FakeSessionController(signedIn: true),
      ),
    ],
  );

  CallController get calls => container.read(callControllerProvider.notifier);

  Widget app({
    double textScale = 1,
    Locale locale = const Locale('en'),
    Widget? home,
  }) => UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TroskyTheme.light(),
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: const [Locale('en'), Locale('fr')],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: CallHost(child: child!),
      ),
      home:
          home ??
          Scaffold(
            body: Center(
              child: TextButton(onPressed: () {}, child: const Text('Map')),
            ),
          ),
    ),
  );

  /// Ends the call and its timers, so the test can end.
  Future<void> close(WidgetTester tester) async {
    calls.hangUp();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 10));
  }
}

void main() {
  Future<CallWorld> open(WidgetTester tester) async {
    setScreenSize(tester, const Size(360, 800));
    final world = CallWorld();
    await tester.pumpWidget(world.app());
    await tester.pump();
    return world;
  }

  Future<void> ring(WidgetTester tester, CallWorld world) async {
    world.server.currentCall = world.server.now = aCall(incoming: true);
    world.line.say(CallStatus.ringing);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('an incoming call covers the app and is answered', (
    tester,
  ) async {
    final world = await open(tester);
    await ring(tester, world);
    expect(find.text('Kofi'), findsOneWidget);
    expect(find.text('Your driver'), findsOneWidget);
    expect(find.text('Incoming call'), findsOneWidget);
    expect(find.text('Map'), findsNothing, reason: 'nothing under it taps');
    expect(world.alert.rings, ['Your driver is calling']);

    await tester.tap(find.byKey(const Key('callAnswer')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Connecting…'), findsOneWidget);
    world.sound.sound.add(CallSoundEvent.otherJoined);
    await tester.pump();
    await tester.pump();
    expect(find.byType(CallHost), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);
    await world.close(tester);
  });

  testWidgets('decline closes it', (tester) async {
    final world = await open(tester);
    await ring(tester, world);
    await tester.tap(find.byKey(const Key('callDecline')));
    await tester.pump();
    expect(find.text('Call ended'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Map'), findsOneWidget);
    expect(world.server.asked, contains('end c1'));
    await world.close(tester);
  });

  testWidgets('Android back keeps the call and gives the app back', (
    tester,
  ) async {
    final world = await open(tester);
    await world.calls.start(bookingId: bookingId, withDriver: true);
    await tester.pump();
    expect(find.text('Ringing…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('On a call with Kofi. Tap to return.'), findsOneWidget);
    expect(world.container.read(callControllerProvider)!.live, isTrue);

    await tester.tap(find.byKey(const Key('callBar')));
    await tester.pump();
    expect(find.text('Ringing…'), findsOneWidget);
    await world.close(tester);
  });

  testWidgets('back is asked for on a first screen too, during a call', (
    tester,
  ) async {
    // Without it Android closes the app, and drops the call on older phones.
    final handled = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handled.add(call.arguments as bool);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final world = await open(tester);
    handled.clear();

    await world.calls.start(bookingId: bookingId, withDriver: true);
    await tester.pump();
    expect(handled, [true]);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(handled, [true, false]);
    await world.close(tester);
  });

  testWidgets('no answer comes back from the bar, to call again', (
    tester,
  ) async {
    final world = await open(tester);
    await world.calls.start(bookingId: bookingId, withDriver: true);
    world.calls.minimise(true);
    world.line.say(CallStatus.missed);
    await tester.pump();
    await tester.pump();
    expect(find.text('No answer.'), findsOneWidget);
    await tester.tap(find.text('Call again'));
    await tester.pump();
    expect(find.text('Ringing…'), findsOneWidget);
    expect(world.server.asked.where((a) => a == 'start b1').length, 2);
    await world.close(tester);
  });

  testWidgets('every button is named and says whether it is on', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final world = await open(tester);
    await world.calls.start(bookingId: bookingId, withDriver: true);
    await tester.pump();
    await tester.tap(find.byKey(const Key('callMute')));
    await tester.pump();
    expect(
      tester.getSemantics(find.byKey(const Key('callMute'))),
      isSemantics(label: 'Mute', isButton: true, isToggled: true),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
    await world.close(tester);
  });

  for (final locale in const [Locale('en'), Locale('fr')]) {
    testWidgets('fits a small phone with large text, $locale', (tester) async {
      setScreenSize(tester, const Size(320, 480));
      final world = CallWorld();
      await tester.pumpWidget(world.app(textScale: 1.3, locale: locale));
      await tester.pump();
      await ring(tester, world);
      expect(tester.takeException(), isNull);
      for (final end in CallEnd.values) {
        world.server.startFailure = null;
        world.container.read(callControllerProvider.notifier).state = CallState(
          phase: CallPhase.over,
          withDriver: true,
          outgoing: true,
          bookingId: bookingId,
          name: 'Kofi',
          end: end,
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$end');
      }
      await world.close(tester);
    });
  }
}
