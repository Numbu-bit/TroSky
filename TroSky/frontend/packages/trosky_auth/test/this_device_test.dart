import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_auth/trosky_auth.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('names only the kind of device: no ID, model or push token', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final android = thisDevice();
    expect(android.deviceName, 'Android phone');
    expect(android.deviceId, isNull);
    expect(android.pushToken, isNull);
    expect(android.platform, isNull);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(thisDevice().deviceName, 'iPhone');
  });
}
