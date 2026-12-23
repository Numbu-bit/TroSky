import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

/// What happens to the sound of a call.
enum CallSoundEvent {
  /// The other person is on the line.
  otherJoined,

  /// They dropped off; they may come back.
  otherLeft,

  /// This phone lost the connection and is getting it back.
  reconnecting,
  reconnected,

  /// This phone is out of the call for good.
  disconnected,
}

/// The sound of one call. A new one is made for each call.
abstract interface class CallEngine {
  /// Opens the microphone, asking for it the first time. False if refused.
  /// Before ringing or answering, so nobody picks up to silence.
  Future<bool> openMicrophone();

  /// Connects to the call. Throws when it can't.
  Future<void> join({required String url, required String token});

  Stream<CallSoundEvent> get events;

  Future<void> setMuted(bool muted);

  /// The loudspeaker, or the earpiece.
  Future<void> setSpeaker(bool on);

  /// Leaves the call and lets go of the microphone. Safe at any time.
  Future<void> leave();
}

/// The sound through LiveKit: each phone talks to LiveKit's server, never to
/// the other phone, so not even an internet address is shared.
class LiveKitCallEngine implements CallEngine {
  final StreamController<CallSoundEvent> _events = StreamController.broadcast();
  lk.LocalAudioTrack? _microphone;
  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  bool _left = false;
  bool _speaker = false;

  /// Speech at 16 kbit/s: clear, and about 0.25 MB a minute each way with
  /// the copy that covers lost packets.
  static const _publish = lk.AudioPublishOptions(
    encoding: lk.AudioEncoding(maxBitrate: 16000),
  );

  @override
  Stream<CallSoundEvent> get events => _events.stream;

  @override
  Future<bool> openMicrophone() async {
    // Its own log would print the call's address and more.
    lk.disableLogging();
    try {
      final microphone = await lk.LocalAudioTrack.create();
      if (_left) {
        await microphone.stop();
        return false;
      }
      _microphone = microphone;
      return true;
    } on Object catch (error) {
      debugPrint('Microphone unavailable: ${error.runtimeType}');
      return false;
    }
  }

  void _say(CallSoundEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  @override
  Future<void> join({required String url, required String token}) async {
    if (_left) return;
    final room = _room = lk.Room(
      roomOptions: lk.RoomOptions(
        defaultAudioPublishOptions: _publish,
        defaultAudioOutputOptions: lk.AudioOutputOptions(speakerOn: _speaker),
      ),
    );
    _listener = room.createListener()
      ..on<lk.ParticipantConnectedEvent>(
        (_) => _say(CallSoundEvent.otherJoined),
      )
      ..on<lk.ParticipantDisconnectedEvent>(
        (_) => _say(CallSoundEvent.otherLeft),
      )
      ..on<lk.RoomReconnectingEvent>((_) => _say(CallSoundEvent.reconnecting))
      ..on<lk.RoomResumingEvent>((_) => _say(CallSoundEvent.reconnecting))
      ..on<lk.RoomReconnectedEvent>((_) => _say(CallSoundEvent.reconnected))
      ..on<lk.RoomDisconnectedEvent>((_) => _say(CallSoundEvent.disconnected));
    await room.connect(url, token);
    if (_left) return;
    if (_microphone case final microphone?) {
      await room.localParticipant?.publishAudioTrack(microphone);
    }
    if (_left) return;
    await setSpeaker(_speaker);
    // They were there first: no event says so.
    if (room.remoteParticipants.isNotEmpty) _say(CallSoundEvent.otherJoined);
  }

  @override
  Future<void> setMuted(bool muted) async {
    // The track itself, so that muting before the call connects holds too.
    // It stays open: Android may not give it back while in another app.
    await (muted
        ? _microphone?.mute(stopOnMute: false)
        : _microphone?.unmute(stopOnMute: false));
  }

  @override
  Future<void> setSpeaker(bool on) async {
    _speaker = on;
    if (_room == null) return;
    try {
      await lk.AudioManager.instance.setSpeakerOutputPreferred(on);
    } on PlatformException catch (error) {
      debugPrint('Speaker not switched: ${error.code}');
    }
  }

  @override
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    final (room, listener, microphone) = (_room, _listener, _microphone);
    _room = null;
    _listener = null;
    _microphone = null;
    try {
      // The microphone first: it must go off even if the rest hangs.
      await microphone?.stop();
      await listener?.dispose();
      await room?.disconnect();
      await room?.dispose();
    } on Object catch (error) {
      debugPrint('Leaving the call: ${error.runtimeType}');
    }
    await _events.close();
  }
}

/// A call without sound: mock mode, where nobody is on the other end.
class SilentCallEngine implements CallEngine {
  final StreamController<CallSoundEvent> _events = StreamController.broadcast();

  @override
  Stream<CallSoundEvent> get events => _events.stream;

  @override
  Future<bool> openMicrophone() async => true;

  @override
  Future<void> join({required String url, required String token}) async =>
      _events.add(CallSoundEvent.otherJoined);

  @override
  Future<void> setMuted(bool muted) async {}

  @override
  Future<void> setSpeaker(bool on) async {}

  @override
  Future<void> leave() async {
    if (!_events.isClosed) await _events.close();
  }
}

/// Makes the engine for the next call.
final callEngineProvider = Provider<CallEngine Function()>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveKitCallEngine.new,
    ApiMode.mock => SilentCallEngine.new,
  },
);
