import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the phone does for a call besides its sound (Android,
/// `MainActivity.kt`): keeps the microphone while the person is in another
/// app, and turns the screen off at the ear so a cheek can't hang up.
abstract interface class CallDevice {
  /// [title] and [text] go on the notification Android shows meanwhile.
  Future<void> begin({required String title, required String text});

  /// Screen off at the ear: with the earpiece, not the loudspeaker.
  Future<void> setAtEar(bool on);

  Future<void> end();
}

class ChannelCallDevice implements CallDevice {
  const ChannelCallDevice();

  static const _channel = MethodChannel('com.trosky.app/call');

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // iOS keeps the microphone through its audio background mode.
    } on PlatformException catch (error) {
      // The call still works while the app is open.
      debugPrint('Call device $method: ${error.code}');
    }
  }

  @override
  Future<void> begin({required String title, required String text}) =>
      _invoke('begin', {'title': title, 'text': text});

  @override
  Future<void> setAtEar(bool on) => _invoke('atEar', on);

  @override
  Future<void> end() => _invoke('end');
}

final callDeviceProvider = Provider<CallDevice>(
  (ref) => const ChannelCallDevice(),
);
