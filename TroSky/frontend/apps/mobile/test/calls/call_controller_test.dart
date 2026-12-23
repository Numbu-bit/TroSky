import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/calls/application/call_controller.dart';
import 'package:mobile/calls/application/call_listener.dart';
import 'package:mobile/calls/data/call_alert.dart';
import 'package:mobile/calls/data/call_device.dart';
import 'package:mobile/calls/data/call_engine.dart';
import 'package:mobile/calls/data/call_line.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_api/trosky_api.dart';

import '../helpers/fakes.dart';
import 'call_helpers.dart';

class _Phone {
  _Phone(this.async, {this.engine, AppMode? mode}) {
    container = ProviderContainer(
      overrides: [
        callRepositoryProvider.overrideWithValue(server),
        callLineProvider.overrideWithValue(line),
        callAlertProvider.overrideWithValue(alert),
        callDeviceProvider.overrideWithValue(device),
        callEngineProvider.overrideWithValue(
          () => sound = engine ?? FakeEngine(),
        ),
        clockProvider.overrideWithValue(() => callStart.add(async.elapsed)),
        telemetryProvider.overrideWithValue(telemetry),
        appModeStoreProvider.overrideWithValue(InMemoryAppModeStore(mode)),
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(signedIn: true),
        ),
      ],
    );
    container.listen(callControllerProvider, (_, _) {});
    calls.words = (
      driverCalling: 'Your driver is calling',
      passengerCalling: 'Your passenger is calling',
      tapToAnswer: 'Tap',
      onCall: 'Call',
      tapToReturn: 'Return',
    );
    settle();
  }

  final FakeAsync async;
  final FakeEngine? engine;
  final server = FakeCalls();
  final line = FakeLine();
  final alert = FakeCallAlert();
  final device = FakeDevice();
  final telemetry = CallTelemetry();
  late FakeEngine sound;
  late final ProviderContainer container;

  CallController get calls => container.read(callControllerProvider.notifier);
  CallState? get call => container.read(callControllerProvider);
  CallPhase? get phase => call?.phase;

  void settle([Duration time = Duration.zero]) => async.elapse(time);

  void ring() {
    unawaited(
      calls.start(bookingId: bookingId, withDriver: true, name: 'Kofi'),
    );
    settle();
  }

  void hear(CallStatus status) {
    server.now = aCall(
      status: status,
      incoming: server.now.incoming,
      withDriver: server.now.withDriver,
    );
    line.say(status);
    settle();
  }

  void beCalled({bool byDriver = true}) {
    server.now = server.currentCall = aCall(
      incoming: true,
      withDriver: byDriver,
    );
    line.say(CallStatus.ringing);
    settle();
  }

  void hearSound(CallSoundEvent event) {
    sound.sound.add(event);
    settle();
  }
}

void _on(String what, void Function(_Phone phone) body, {FakeEngine? engine}) {
  test(what, () {
    TestWidgetsFlutterBinding.ensureInitialized();
    fakeAsync((async) {
      final phone = _Phone(async, engine: engine);
      body(phone);
      phone.container.dispose();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty, reason: 'nothing left running');
    });
  });
}

void main() {
  group('calling', () {
    _on('rings, connects once answered, and hangs up', (phone) {
      phone.ring();
      expect(phone.phase, CallPhase.ringing);
      expect(phone.sound.joined, isNull, reason: 'minutes cost money');
      expect(phone.device.busy, isTrue);

      phone.hear(CallStatus.answered);
      expect(phone.phase, CallPhase.connecting);
      expect(phone.sound.joined, 'wss://calls');
      expect(phone.device.atEar, isTrue);

      phone.hearSound(CallSoundEvent.otherJoined);
      expect(phone.phase, CallPhase.talking);
      phone.settle(const Duration(seconds: 42));

      phone.calls.hangUp();
      phone.settle();
      expect(phone.call!.end, CallEnd.hungUp);
      expect(phone.server.asked, contains('end c1'));
      expect(phone.sound.left, isTrue);
      expect(phone.device.busy, isFalse);
      expect(phone.telemetry.last('call_over'), {
        'reason': 'hungUp',
        'outgoing': true,
        'seconds': 42,
      });

      phone.settle(const Duration(seconds: 2));
      expect(phone.call, isNull, reason: 'the screen goes by itself');
    });

    _on('hears of the answer without the line, by asking', (phone) {
      phone.ring();
      phone.server.now = aCall(status: CallStatus.answered);
      phone.settle(CallController.askEvery);
      expect(phone.phase, CallPhase.connecting);
    });

    _on('nobody picks up', (phone) {
      phone.ring();
      phone.settle(const Duration(seconds: 47));
      expect(phone.call!.end, CallEnd.noAnswer);
      expect(phone.server.asked, contains('end c1'));
      phone.settle(const Duration(seconds: 10));
      expect(phone.call!.end!.canRetry, isTrue, reason: 'stays to try again');
    });

    _on('they decline', (phone) {
      phone.ring();
      phone.hear(CallStatus.declined);
      expect(phone.call!.end, CallEnd.declined);
    });

    _on('hung up before the server answered: they stop ringing', (phone) {
      phone.server.slowStart = Completer();
      phone.ring();
      expect(phone.phase, CallPhase.starting);
      phone.calls.hangUp();
      phone.server.slowStart!.complete();
      phone.settle();
      expect(phone.server.asked.last, 'end c1');
      expect(phone.call!.end, CallEnd.hungUp);
    });

    _on(
      'without the microphone nobody is rung',
      (phone) {
        phone.ring();
        expect(phone.call!.end, CallEnd.noMicrophone);
        expect(phone.server.asked, isNot(contains('start b1')));
      },
      engine: FakeEngine(microphone: false),
    );

    for (final (code, end) in [
      ('CALLS_UNAVAILABLE', CallEnd.unavailable),
      ('CALLS_CLOSED', CallEnd.closed),
      ('CALLEE_BUSY', CallEnd.busy),
      ('SOMETHING_NEW', CallEnd.failed),
    ]) {
      _on('$code says why', (phone) {
        phone.server.startFailure = refused(code);
        phone.ring();
        expect(phone.call!.end, end);
        expect(phone.sound.left, isTrue);
      });
    }

    _on('no internet', (phone) {
      phone.server.startFailure = const NetworkFailure();
      phone.ring();
      expect(phone.call!.end, CallEnd.offline);
    });

    _on('both call at once: the other call shows', (phone) {
      phone.server
        ..startFailure = refused('CALL_INCOMING')
        ..currentCall = aCall(id: 'c2', incoming: true);
      phone.ring();
      expect(phone.phase, CallPhase.incoming);
      expect(phone.call!.callId, 'c2');
    });

    _on('calling back after an answer that failed shows their call', (phone) {
      phone.beCalled();
      phone.server
        ..answerFailure = const NetworkFailure()
        ..currentCall = aCall(incoming: true);
      unawaited(phone.calls.answer());
      phone.settle();
      expect(phone.phase, CallPhase.over);

      phone.server.startFailure = refused('CALL_INCOMING');
      phone.ring();
      expect(phone.phase, CallPhase.incoming);
      expect(phone.call!.callId, 'c1');
    });

    _on('a second tap brings the call back, and rings nobody', (phone) {
      phone.ring();
      phone.calls.minimise(true);
      phone.ring();
      expect(phone.call!.minimised, isFalse);
      expect(phone.server.asked.where((a) => a.startsWith('start')).length, 1);
    });
  });

  group('being called', () {
    _on('rings, is answered, and talks', (phone) {
      phone.beCalled();
      expect(phone.phase, CallPhase.incoming);
      expect(phone.alert.rings, ['Your driver is calling']);

      unawaited(phone.calls.answer());
      phone.settle();
      expect(phone.alert.ringing, isFalse);
      expect(phone.sound.joined, 'wss://calls');
      phone.hearSound(CallSoundEvent.otherJoined);
      expect(phone.phase, CallPhase.talking);

      phone.hear(CallStatus.ended);
      expect(phone.call!.end, CallEnd.hungUp);
    });

    _on('declines', (phone) {
      phone.beCalled(byDriver: false);
      expect(phone.alert.rings, ['Your passenger is calling']);
      phone.calls.hangUp();
      phone.settle();
      expect(phone.server.asked.last, 'end c1');
      expect(phone.alert.ringing, isFalse);
    });

    _on('a declined call does not ring again while the server is slow', (
      phone,
    ) {
      phone.beCalled();
      phone.server.endFailure = const NetworkFailure();
      phone.calls.hangUp();
      phone.settle(const Duration(seconds: 10));
      unawaited(phone.calls.check());
      phone.settle();
      expect(phone.call, isNull);
      expect(phone.server.asked.where((a) => a == 'end c1').length, 3);
    });

    _on('the caller gives up', (phone) {
      phone.beCalled();
      phone.hear(CallStatus.cancelled);
      expect(phone.call!.end, CallEnd.callerGaveUp);
      expect(phone.alert.ringing, isFalse);
    });

    _on('stops by itself when no news comes', (phone) {
      phone.beCalled();
      phone.settle(const Duration(seconds: 46));
      expect(phone.call!.end, CallEnd.callerGaveUp);
    });

    _on('answered on another phone', (phone) {
      phone.beCalled();
      phone.hear(CallStatus.answered);
      expect(phone.call!.end, CallEnd.answeredElsewhere);
    });

    _on(
      'answering without the microphone lets the caller go',
      (phone) {
        phone.beCalled();
        unawaited(phone.calls.answer());
        phone.settle();
        expect(phone.call!.end, CallEnd.noMicrophone);
        expect(phone.server.asked.last, 'end c1');
      },
      engine: FakeEngine(microphone: false),
    );

    _on('answered too late', (phone) {
      phone.beCalled();
      phone.server.answerFailure = refused('CALL_OVER');
      unawaited(phone.calls.answer());
      phone.settle();
      expect(phone.call!.end, CallEnd.callerGaveUp);
    });
  });

  group('talking', () {
    void talk(_Phone phone) {
      phone
        ..ring()
        ..hear(CallStatus.answered)
        ..hearSound(CallSoundEvent.otherJoined);
    }

    _on('a dropped connection comes back, and the time goes on', (phone) {
      talk(phone);
      final since = phone.call!.talkingSince;
      phone.hearSound(CallSoundEvent.reconnecting);
      expect(phone.phase, CallPhase.reconnecting);
      phone.settle(const Duration(seconds: 10));
      phone.hearSound(CallSoundEvent.reconnected);
      expect(phone.phase, CallPhase.talking);
      expect(phone.call!.talkingSince, since);
      phone.settle(CallController.waitForThem);
      expect(phone.phase, CallPhase.talking);
    });

    _on('gone for too long hangs up', (phone) {
      talk(phone);
      phone.hearSound(CallSoundEvent.otherLeft);
      phone.settle(CallController.waitForThem);
      expect(phone.call!.end, CallEnd.lost);
      expect(phone.server.asked.last, 'end c1');
    });

    _on('they hung up and only the sound says so', (phone) {
      talk(phone);
      phone.server.now = aCall(status: CallStatus.ended);
      phone.hearSound(CallSoundEvent.disconnected);
      expect(phone.call!.end, CallEnd.hungUp);
    });

    _on('no sound within the limit', (phone) {
      phone
        ..ring()
        ..hear(CallStatus.answered);
      phone.settle(CallController.connectWithin);
      expect(phone.call!.end, CallEnd.lost);
    });

    _on('the call service cannot be reached', (phone) {
      phone
        ..ring()
        ..hear(CallStatus.answered);
      expect(phone.call!.end, CallEnd.lost);
      expect(phone.server.asked, contains('end c1'));
    }, engine: FakeEngine(canJoin: false));

    _on('ends at the longest a call may be', (phone) {
      talk(phone);
      phone.settle(const Duration(minutes: 10, seconds: 3));
      expect(phone.call, isNull);
      expect(phone.server.asked, contains('end c1'));
    });

    _on('mute and speaker', (phone) {
      talk(phone);
      phone.calls
        ..toggleMute()
        ..toggleSpeaker();
      phone.settle();
      expect(phone.sound.muted, isTrue);
      expect(phone.sound.speaker, isTrue);
      expect(phone.device.atEar, isFalse, reason: 'the screen stays on');
    });

    _on('a driver starts on the loudspeaker', (phone) {
      unawaited(phone.calls.start(bookingId: bookingId, withDriver: false));
      phone.settle();
      expect(phone.sound.speaker, isTrue);
    });
  });

  test('no event about a call loses a field, or holds a name or an id', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    fakeAsync((async) {
      final phone = _Phone(async)
        ..ring()
        ..hear(CallStatus.answered)
        ..hearSound(CallSoundEvent.otherJoined);
      phone.calls
        ..toggleMute()
        ..toggleSpeaker()
        ..hangUp();
      phone.settle(const Duration(seconds: 2));
      phone.server.currentCall = aCall(id: 'c2', incoming: true);
      unawaited(phone.calls.check());
      phone.settle();
      expect(phone.telemetry.events.length, 6);
      for (final event in phone.telemetry.events) {
        expect(event.sanitised, event.params, reason: event.name);
        expect('${event.params}', isNot(contains('Kofi')));
        expect('${event.params}', isNot(contains('c1')));
      }
      phone.container.dispose();
    });
  });

  group('listening', () {
    void listen(
      String what,
      void Function(_Phone phone) body, {
      AppMode mode = AppMode.passenger,
    }) => test(what, () {
      TestWidgetsFlutterBinding.ensureInitialized();
      _lifecycle(AppLifecycleState.resumed);
      fakeAsync((async) {
        final phone = _Phone(async, mode: mode);
        phone.container.listen(appModeControllerProvider, (_, _) {});
        phone.settle();
        phone.server.asked.clear();
        body(phone);
        phone.container.dispose();
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
        _lifecycle(AppLifecycleState.resumed);
      });
    });

    void start(_Phone phone) {
      phone.container.listen(callListenerProvider, (_, _) {});
      phone.settle();
    }

    listen('holds the line only while they can be called', (phone) {
      phone.server.canBeCalled = false;
      start(phone);
      expect(phone.line.isOpen, isFalse);

      // Their trip is about to start.
      phone.server.canBeCalled = true;
      phone.settle(CallListener.askEvery);
      expect(phone.line.isOpen, isTrue);
    });

    listen('holds it for their own call, whatever the server says', (phone) {
      phone.server.canBeCalled = false;
      start(phone);
      phone.ring();
      expect(phone.line.isOpen, isTrue);
      phone.calls.hangUp();
      phone.settle();
      expect(phone.line.isOpen, isFalse);
    });

    listen('a call that began before the line was up shows', (phone) {
      start(phone);
      phone.server.currentCall = aCall(incoming: true);
      phone.line.connected();
      phone.settle();
      expect(phone.phase, CallPhase.incoming);
    });

    listen('a passenger lets go in the background and asks on return', (phone) {
      start(phone);
      _lifecycle(AppLifecycleState.inactive);
      _lifecycle(AppLifecycleState.hidden);
      phone.settle();
      expect(phone.line.isOpen, isFalse);
      phone.server.asked.clear();
      phone.settle(const Duration(minutes: 20));
      expect(phone.server.asked, isEmpty, reason: 'no data in the background');
      _lifecycle(AppLifecycleState.inactive);
      phone.settle();
      expect(phone.server.asked, contains('current'));
      expect(phone.line.isOpen, isTrue);
    });

    listen("a driver's line stays open in the background", (phone) {
      start(phone);
      _lifecycle(AppLifecycleState.inactive);
      _lifecycle(AppLifecycleState.hidden);
      phone.settle();
      expect(phone.line.isOpen, isTrue);
    }, mode: AppMode.driver);
  });
}

void _lifecycle(AppLifecycleState state) =>
    WidgetsBinding.instance.handleAppLifecycleStateChanged(state);
