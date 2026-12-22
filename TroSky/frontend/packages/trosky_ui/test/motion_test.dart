import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// Pressed looks and the skeleton pulse (decision 84).
void main() {
  Future<void> pump(WidgetTester tester, Widget child, {bool still = false}) =>
      tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: child),
          ),
        ),
      );

  double opacity(WidgetTester tester) =>
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value;

  Widget pressable(VoidCallback? onTap) => TroskyPressable(
    onTap: onTap,
    child: const SizedBox.square(dimension: 60),
  );

  for (final still in [false, true]) {
    testWidgets('pressable: dims while held and taps once (still: $still)', (
      tester,
    ) async {
      var taps = 0;
      await pump(tester, pressable(() => taps++), still: still);
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(TroskyPressable)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(opacity(tester), TroskyOpacity.o70);
      await finger.up();
      if (still) {
        await tester.pump();
      } else {
        await tester.pumpAndSettle();
      }
      expect(opacity(tester), 1);
      expect(taps, 1);
    });
  }

  testWidgets('pressable: a quick tap still shows', (tester) async {
    await pump(tester, pressable(() {}));
    await tester.tap(find.byType(TroskyPressable));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(tester), lessThan(1));
    await tester.pumpAndSettle();
  });

  testWidgets('pressable: nothing to tap, nothing to see', (tester) async {
    await pump(tester, pressable(null));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(TroskyPressable)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(opacity(tester), 1);
    await finger.up();
  });

  testWidgets('pressable: removed while held', (tester) async {
    await pump(tester, pressable(() {}));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(TroskyPressable)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await pump(tester, const SizedBox());
    await finger.up();
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton: fades in and out, still with reduce motion', (
    tester,
  ) async {
    const skeleton = TroskySkeleton(width: 100, height: 20);
    await pump(tester, skeleton);
    expect(opacity(tester), 1);
    await tester.pump(TroskyMotion.pulseDuration ~/ 2);
    expect(opacity(tester), closeTo(TroskyOpacity.o50, 0.01));
    await pump(tester, skeleton, still: true);
    await tester.pump(const Duration(milliseconds: 700));
    expect(opacity(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
