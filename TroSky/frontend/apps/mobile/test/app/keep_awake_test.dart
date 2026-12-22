import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/keep_awake.dart';

void main() {
  testWidgets('keeps the screen on while shown; nested ones are counted', (
    tester,
  ) async {
    final calls = <bool>[];
    Widget app(Widget child) => ProviderScope(
      overrides: [
        keepScreenOnProvider.overrideWithValue((on) async => calls.add(on)),
      ],
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    );

    await tester.pumpWidget(
      app(const TroskyKeepAwake(child: TroskyKeepAwake(child: SizedBox()))),
    );
    expect(calls, [true]);

    // The inner one goes: still on.
    await tester.pumpWidget(app(const TroskyKeepAwake(child: SizedBox())));
    expect(calls, [true]);

    // The last one goes: off.
    await tester.pumpWidget(app(const SizedBox()));
    expect(calls, [true, false]);
  });
}
