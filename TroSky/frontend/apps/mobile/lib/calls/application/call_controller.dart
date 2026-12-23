import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import '../../app/telemetry.dart';
import '../data/call_alert.dart';
import '../data/call_device.dart';
import '../data/call_engine.dart';
import '../data/call_line.dart';

/// "Kofi" of "Kofi Mensah"; null when there is no name.
String? firstNameOf(String? fullName) => fullName
    ?.trim()
    .split(RegExp(r'\s+'))
    .where((n) => n.isNotEmpty)
    .firstOrNull;

enum CallPhase {
  /// Getting the microphone and asking the server to ring them.
  starting,

  /// Their phone rings.
  ringing,

  /// This phone rings.
  incoming,

  /// Picked up; the sound is on its way.
  connecting,
  talking,

  /// One of the two lost the connection for now.
  reconnecting,
  over,
}

/// Why a call is over, or never began.
enum CallEnd {
  hungUp,
  declined,
  noAnswer,

  /// They stopped ringing before this person picked up.
  callerGaveUp,

  /// This person picked up on another phone of theirs.
  answeredElsewhere,
  busy,

  /// Too early, or the trip is over.
  closed,

  /// The backend has no call service.
  unavailable,
  noMicrophone,
  offline,
  tooMany,

  /// The connection went in the middle of it.
  lost,
  failed;

  /// Worth another go from the same screen.
  bool get canRetry => switch (this) {
    noAnswer || busy || offline || lost || failed || noMicrophone => true,
    _ => false,
  };

  /// Nothing more to read or do: the screen goes by itself.
  bool get closesItself => switch (this) {
    hungUp || callerGaveUp || answeredElsewhere => true,
    _ => false,
  };
}

/// The call on this phone, as its screen shows it.
@immutable
class CallState {
  const CallState({
    required this.phase,
    required this.withDriver,
    required this.outgoing,
    this.bookingId,
    this.callId,
    this.name,
    this.talkingSince,
    this.muted = false,
    this.speaker = false,
    this.minimised = false,
    this.end,
  });

  final CallPhase phase;

  /// The other person is the driver; if not, a passenger.
  final bool withDriver;
  final bool outgoing;
  final String? bookingId;
  final String? callId;

  /// Their first name.
  final String? name;
  final DateTime? talkingSince;
  final bool muted;
  final bool speaker;

  /// Behind the app, as a bar at the top.
  final bool minimised;

  /// Only when [phase] is [CallPhase.over].
  final CallEnd? end;

  bool get live => phase != CallPhase.over;

  CallState copyWith({
    CallPhase? phase,
    String? callId,
    String? name,
    DateTime? talkingSince,
    bool? muted,
    bool? speaker,
    bool? minimised,
    CallEnd? end,
  }) => CallState(
    phase: phase ?? this.phase,
    withDriver: withDriver,
    outgoing: outgoing,
    bookingId: bookingId,
    callId: callId ?? this.callId,
    name: name ?? this.name,
    talkingSince: talkingSince ?? this.talkingSince,
    muted: muted ?? this.muted,
    speaker: speaker ?? this.speaker,
    minimised: minimised ?? this.minimised,
    end: end ?? this.end,
  );
}

/// What Android's notifications say. Set by the host, which has the
/// person's language.
typedef CallWords = ({
  String driverCalling,
  String passengerCalling,
  String tapToAnswer,
  String onCall,
  String tapToReturn,
});

/// The one call this phone can be in, from ringing to hanging up.
///
/// The backend decides what a call is up to: it says so on [CallLine], and
/// is asked every [askEvery] while someone's phone rings, for when the line
/// is down. The sound ([CallEngine]) only joins once the call is answered.
class CallController extends Notifier<CallState?> {
  static const askEvery = Duration(seconds: 3);

  /// How long the other person may be gone before this phone hangs up.
  static const waitForThem = Duration(seconds: 20);

  /// The longest both phones may take to connect the sound.
  static const connectWithin = Duration(seconds: 25);

  /// How long an ended call stays up, if there is nothing to do about it.
  static const lingers = Duration(milliseconds: 1500);

  CallEngine? _engine;
  StreamSubscription<CallSoundEvent>? _sound;

  /// The timer the phase runs on: rung out, not connected, gone too long.
  Timer? _deadline;
  Timer? _ask;
  Timer? _tooLong;
  Timer? _closing;

  /// Counts calls, so that an answer to an earlier one is dropped.
  int _turn = 0;

  CallWords? words;

  CallRepository get _calls => ref.read(callRepositoryProvider);

  @override
  CallState? build() {
    final alert = ref.read(callAlertProvider);
    final device = ref.read(callDeviceProvider);
    final news = ref
        .watch(callLineProvider)
        .news
        .listen((news) => _heard(news.callId, news.status));
    ref
      ..listen(sessionControllerProvider, (_, session) {
        if (session.value case SessionUnauthenticated() || SessionExpired()) {
          _reset();
          state = null;
        }
      })
      ..onDispose(() {
        _turn++;
        unawaited(news.cancel());
        _stopTimers();
        unawaited(_sound?.cancel());
        unawaited(_engine?.leave());
        unawaited(alert.stop());
        unawaited(device.end());
      });
    return null;
  }

  void _emit(String name, [Map<String, Object> props = const {}]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, props));

  void _stopTimers() {
    _deadline?.cancel();
    _ask?.cancel();
    _tooLong?.cancel();
    _closing?.cancel();
  }

  /// Lets go of everything the last call held.
  void _reset() {
    _turn++;
    _stopTimers();
    unawaited(_sound?.cancel());
    _sound = null;
    unawaited(_engine?.leave());
    _engine = null;
    unawaited(ref.read(callAlertProvider).stop());
    unawaited(ref.read(callDeviceProvider).end());
  }

  // ---- calling -------------------------------------------------------------

  /// Rings the other person on [bookingId]. In a call already, it brings
  /// that one back instead.
  Future<void> start({
    required String bookingId,
    required bool withDriver,
    String? name,
  }) async {
    if (state?.live ?? false) return minimise(false);
    _reset();
    final turn = _turn;
    state = CallState(
      phase: CallPhase.starting,
      withDriver: withDriver,
      outgoing: true,
      bookingId: bookingId,
      name: name,
      // A driver's hands are busy.
      speaker: !withDriver,
    );
    if (!await _prepareSound(turn)) return;
    final result = await _calls.start(bookingId);
    if (turn != _turn) {
      // Hung up before the server answered: don't leave them ringing.
      if (result case Ok(:final value)) unawaited(_calls.end(value.call.id));
      return;
    }
    switch (result) {
      case Ok(:final value):
        final call = value.call;
        state = state!.copyWith(
          phase: CallPhase.ringing,
          callId: call.id,
          name: call.otherPartyName,
        );
        _join = value;
        _emit('call_started', {'to': withDriver ? 'driver' : 'passenger'});
        // The server's own ring time, whatever this phone's clock says, and
        // a little longer so that the server calls it missed, not cancelled.
        _deadline = Timer(
          call.expiresAt.difference(call.createdAt) +
              const Duration(seconds: 1),
          () => unawaited(_endRing(call.id)),
        );
        _keepAsking(call.id);
      case Err(:final failure):
        if (failure.code == 'CALL_INCOMING') {
          // They are ringing this phone at the same moment, or still are
          // after an answer that failed here: that call isn't over.
          _reset();
          _lastOver = null;
          state = null;
          await check();
          return;
        }
        _finish(_whyNot(failure));
    }
  }

  CallJoinResponse? _join;
  String? _lastOver;

  static CallEnd _whyNot(AppFailure failure) => switch (failure.code) {
    'CALLS_UNAVAILABLE' => CallEnd.unavailable,
    'CALLS_CLOSED' => CallEnd.closed,
    'CALLEE_BUSY' => CallEnd.busy,
    'CALL_OVER' => CallEnd.callerGaveUp,
    _ => switch (failure) {
      NetworkFailure() || TimeoutFailure() => CallEnd.offline,
      NotFoundFailure() => CallEnd.closed,
      RateLimitedFailure() => CallEnd.tooMany,
      _ => CallEnd.failed,
    },
  };

  /// Nobody picked up. The server settles it as missed.
  Future<void> _endRing(String callId) async {
    final turn = _turn;
    final result = await _calls.end(callId);
    if (turn != _turn || state?.phase != CallPhase.ringing) return;
    // Picked up in the last moment: ending it has hung up on them.
    if (result case Ok(:final value) when value.status == CallStatus.ended) {
      return _finish(CallEnd.lost);
    }
    _finish(CallEnd.noAnswer);
  }

  /// Asks after [callId] while a phone rings, in case the line is down.
  void _keepAsking(String callId) {
    _ask?.cancel();
    _ask = Timer.periodic(askEvery, (_) async {
      if (await _calls.call(callId) case Ok(:final value)) {
        _heard(callId, value.status);
      }
    });
  }

  // ---- being called --------------------------------------------------------

  /// Asks the server for a call to this person. Returns whether they can be
  /// called at all now, or null when the server gave no answer.
  Future<bool?> check() async {
    final result = await _calls.current();
    if (!ref.mounted) return null;
    if (result case Ok(:final value)) {
      if (value.call case final call?) _show(call);
      return value.canBeCalled;
    }
    return null;
  }

  void _show(CallResponse call) {
    if (state?.live ?? false) return;
    // An answered or outgoing call this app knows nothing of was cut off
    // with the app, or is on another phone: nothing to show here.
    if (!call.incoming || call.status != CallStatus.ringing) return;
    // Over here already, and the server hasn't heard yet.
    if (_lastOver == call.id) return;
    _reset();
    state = CallState(
      phase: CallPhase.incoming,
      withDriver: call.withDriver,
      outgoing: false,
      bookingId: call.bookingId,
      callId: call.id,
      name: call.otherPartyName,
      speaker: !call.withDriver,
    );
    _emit('call_incoming_shown', {
      'from': call.withDriver ? 'driver' : 'passenger',
    });
    final rings = call.expiresAt.difference(call.createdAt);
    if (words case final words?) {
      unawaited(
        ref
            .read(callAlertProvider)
            .ring(
              title: call.withDriver
                  ? words.driverCalling
                  : words.passengerCalling,
              body: words.tapToAnswer,
              atMost: rings,
            ),
      );
    }
    _deadline = Timer(rings, () => _finish(CallEnd.callerGaveUp));
    _keepAsking(call.id);
  }

  Future<void> answer() async {
    final call = state;
    final callId = call?.callId;
    if (call?.phase != CallPhase.incoming || callId == null) return;
    _stopTimers();
    unawaited(ref.read(callAlertProvider).stop());
    final turn = _turn;
    state = call!.copyWith(phase: CallPhase.connecting);
    if (!await _prepareSound(turn)) return;
    final result = await _calls.answer(callId);
    if (turn != _turn) return;
    switch (result) {
      case Ok(:final value):
        _join = value;
        _emit('call_answered');
        await _connect(value.call);
      case Err(:final failure):
        _finish(_whyNot(failure));
    }
  }

  // ---- the sound -----------------------------------------------------------

  /// The microphone, and Android's leave to keep it in the background,
  /// which it only gives while the app is open. False when the call is over.
  Future<bool> _prepareSound(int turn) async {
    final engine = _engine = ref.read(callEngineProvider)();
    _sound = engine.events.listen(_onSound);
    unawaited(engine.setSpeaker(state!.speaker));
    final open = await engine.openMicrophone();
    if (turn != _turn) return false;
    if (!open) {
      // A caller needn't wait for a phone that can't speak.
      _hangUp(CallEnd.noMicrophone);
      return false;
    }
    if (words case final words?) {
      await ref
          .read(callDeviceProvider)
          .begin(title: words.onCall, text: words.tapToReturn);
    }
    if (turn != _turn) {
      // Over meanwhile, and [begin] may have come after its [end].
      unawaited(ref.read(callDeviceProvider).end());
      return false;
    }
    return true;
  }

  Future<void> _connect(CallResponse call) async {
    final (engine, join, turn) = (_engine, _join, _turn);
    if (engine == null || join == null) return _finish(CallEnd.failed);
    _join = null;
    _stopTimers();
    state = state!.copyWith(phase: CallPhase.connecting);
    unawaited(ref.read(callDeviceProvider).setAtEar(!state!.speaker));
    _deadline = Timer(connectWithin, () => _hangUp(CallEnd.lost));
    if (call.answeredAt case final answered?) {
      _tooLong = Timer(
        call.expiresAt.difference(answered),
        () => _hangUp(CallEnd.hungUp),
      );
    }
    try {
      await engine.join(url: join.url, token: join.token);
    } on Object catch (error) {
      debugPrint('Call not connected: ${error.runtimeType}');
      if (turn == _turn) _hangUp(CallEnd.lost);
    }
  }

  void _onSound(CallSoundEvent event) {
    final call = state;
    if (call == null || !call.live) return;
    switch (event) {
      case CallSoundEvent.otherJoined:
        _talk();
      case CallSoundEvent.reconnected:
        if (call.talkingSince != null) _talk();
      case CallSoundEvent.otherLeft || CallSoundEvent.reconnecting:
        if (call.talkingSince == null) return;
        state = call.copyWith(phase: CallPhase.reconnecting);
        _deadline?.cancel();
        _deadline = Timer(waitForThem, () => _hangUp(CallEnd.lost));
        // Most likely they hung up, and the news of it is on its way.
        _askOnce(call.callId);
      case CallSoundEvent.disconnected:
        // The server closes the room when a call ends: ask which it was.
        _askOnce(call.callId, otherwise: CallEnd.lost);
    }
  }

  void _talk() {
    _deadline?.cancel();
    final call = state!;
    if (call.talkingSince == null) _emit('call_connected');
    state = call.copyWith(
      phase: CallPhase.talking,
      talkingSince: call.talkingSince ?? ref.read(clockProvider)(),
    );
  }

  Future<void> _askOnce(String? callId, {CallEnd? otherwise}) async {
    if (callId == null) return;
    final turn = _turn;
    final result = await _calls.call(callId);
    if (turn != _turn || !(state?.live ?? false)) return;
    if (result case Ok(:final value) when !value.status.live) {
      _heard(callId, value.status);
    } else if (otherwise != null) {
      _hangUp(otherwise);
    }
  }

  // ---- what the server says --------------------------------------------------

  void _heard(String callId, CallStatus status) {
    final call = state;
    if (call == null || !call.live) {
      // The first anyone hears of a call to this person.
      if (status == CallStatus.ringing) unawaited(check());
      return;
    }
    if (call.callId != callId) return;
    switch (status) {
      case CallStatus.ringing:
        break;
      case CallStatus.answered:
        if (call.phase == CallPhase.ringing) {
          unawaited(_answered(callId));
        } else if (call.phase == CallPhase.incoming) {
          _finish(CallEnd.answeredElsewhere);
        }
      case CallStatus.ended:
        _finish(CallEnd.hungUp);
      case CallStatus.declined:
        _finish(call.outgoing ? CallEnd.declined : CallEnd.hungUp);
      case CallStatus.missed:
        _finish(call.outgoing ? CallEnd.noAnswer : CallEnd.callerGaveUp);
      case CallStatus.cancelled:
        _finish(call.outgoing ? CallEnd.hungUp : CallEnd.callerGaveUp);
    }
  }

  /// They picked up. Its times come from the server, for the longest call.
  Future<void> _answered(String callId) async {
    _stopTimers();
    final turn = _turn;
    state = state!.copyWith(phase: CallPhase.connecting);
    final joining = _join?.call;
    if (joining == null) return _hangUp(CallEnd.failed);
    // Both phones connect at once: don't wait for the times first.
    unawaited(_connect(joining));
    if (await _calls.call(callId) case Ok(
      :final value,
    ) when turn == _turn && value.answeredAt != null) {
      _tooLong?.cancel();
      _tooLong = Timer(
        value.expiresAt.difference(value.answeredAt!),
        () => _hangUp(CallEnd.hungUp),
      );
    }
  }

  // ---- the buttons -----------------------------------------------------------

  /// Hangs up, declines or stops ringing.
  void hangUp() => _hangUp(CallEnd.hungUp);

  void _hangUp(CallEnd end) {
    final call = state;
    if (call == null || !call.live) return;
    if (call.callId case final id?) unawaited(_tellServer(id));
    _finish(end);
  }

  /// Twice more if it doesn't get through; after that the server's own
  /// clock ends the call.
  Future<void> _tellServer(String callId) async {
    for (final wait in const [Duration.zero, askEvery, askEvery]) {
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      if (!ref.mounted) return;
      final failure = (await _calls.end(callId)).failureOrNull;
      if (failure is! NetworkFailure && failure is! TimeoutFailure) return;
    }
  }

  void toggleMute() {
    final call = state;
    if (call == null || !call.live) return;
    state = call.copyWith(muted: !call.muted);
    unawaited(_engine?.setMuted(!call.muted));
    _emit('call_muted', {'on': !call.muted});
  }

  void toggleSpeaker() {
    final call = state;
    if (call == null || !call.live) return;
    final on = !call.speaker;
    state = call.copyWith(speaker: on);
    unawaited(_engine?.setSpeaker(on));
    unawaited(ref.read(callDeviceProvider).setAtEar(!on));
    _emit('call_speaker', {'on': on});
  }

  void minimise(bool on) {
    if (state case final call? when call.live) {
      state = call.copyWith(minimised: on);
    }
  }

  /// Closes the screen of a call that is over.
  void dismiss() {
    if (state?.live ?? true) return;
    _reset();
    state = null;
  }

  Future<void> retry() async {
    final call = state;
    final bookingId = call?.bookingId;
    if (call == null || call.live || bookingId == null) return;
    await start(
      bookingId: bookingId,
      withDriver: call.withDriver,
      name: call.name,
    );
  }

  void _finish(CallEnd end) {
    final call = state;
    if (call == null || !call.live) return;
    _lastOver = call.callId;
    final since = call.talkingSince;
    _emit('call_over', {
      'reason': end.name,
      'outgoing': call.outgoing,
      'seconds': since == null
          ? 0
          : ref.read(clockProvider)().difference(since).inSeconds,
    });
    _reset();
    // Something to read brings the screen back; "Call ended" doesn't.
    state = call.copyWith(
      phase: CallPhase.over,
      end: end,
      minimised: call.minimised && end.closesItself,
    );
    if (end.closesItself) _closing = Timer(lingers, dismiss);
  }
}

final callControllerProvider = NotifierProvider<CallController, CallState?>(
  CallController.new,
);
