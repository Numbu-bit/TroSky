@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/calls/application/call_controller.dart';
import 'package:mobile/calls/presentation/call_host.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../helpers/fakes.dart';
import 'call_helpers.dart';
import 'call_host_test.dart' show CallWorld;

void main() {
  CallState state(CallPhase phase, {CallEnd? end, bool minimised = false}) =>
      CallState(
        phase: phase,
        withDriver: true,
        outgoing: phase != CallPhase.incoming,
        bookingId: bookingId,
        callId: 'c1',
        name: 'Kofi',
        talkingSince: callStart,
        speaker: phase == CallPhase.talking,
        minimised: minimised,
        end: end,
      );

  for (final (name, call) in [
    ('call_ringing', state(CallPhase.ringing)),
    ('call_incoming', state(CallPhase.incoming)),
    ('call_talking', state(CallPhase.talking)),
    ('call_no_answer', state(CallPhase.over, end: CallEnd.noAnswer)),
    ('call_no_microphone', state(CallPhase.over, end: CallEnd.noMicrophone)),
    ('call_bar', state(CallPhase.talking, minimised: true)),
  ]) {
    testWidgets(name, (tester) async {
      setScreenSize(tester, const Size(360, 800));
      tester.view.padding = const FakeViewPadding(top: 24);
      debugDisableShadows = false;
      final world = CallWorld();
      try {
        await tester.pumpWidget(
          world.app(home: Scaffold(backgroundColor: TroskyColors.background)),
        );
        await tester.pump();
        world.calls.state = call;
        await tester.pump();
        await expectLater(
          find.byType(CallHost),
          matchesGoldenFile('goldens/$name.png'),
        );
        await world.close(tester);
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}
