import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

/// The camera of the map on screen.
MapCamera mapCamera(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

/// Twists the map on screen by [degrees], clockwise, with two fingers
/// around its middle.
Future<void> twistMap(WidgetTester tester, double degrees) async {
  final middle = tester.getCenter(find.byType(FlutterMap));
  Offset finger(double turned) =>
      Offset.fromDirection(turned * math.pi / 180, 50);
  final one = await tester.startGesture(middle + finger(0), pointer: 11);
  final two = await tester.startGesture(middle - finger(0), pointer: 12);
  // The first moves win the gesture; they are lost to the twist itself.
  const steps = 60;
  for (var i = 1; i <= steps; i++) {
    final at = finger(degrees * i / steps);
    await one.moveTo(middle + at);
    await two.moveTo(middle - at);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await one.up();
  await two.up();
  await tester.pumpAndSettle();
}
