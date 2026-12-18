// TroskyPrivacyCover paints only on iOS, and only while backgrounding
// with a sensitive screen mounted. On Android a stray `inactive` from
// FLAG_SECURE must never leave the navy cover over a foreground screen
// (bug-hunt Dec 2026, Bug #2).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/secure_window.dart';
import 'package:trosky_ui/trosky_ui.dart';

Finder _cover() => find.byWidgetPredicate(
  (w) => w is ColoredBox && w.color == TroskyColors.navy,
);

Future<void> _pump(WidgetTester tester) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    secureWindowChannelForTest,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      secureWindowChannelForTest,
      null,
    ),
  );
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(
        home: TroskyPrivacyCover(
          child: TroskySecureScreen(child: Text('form')),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Android: a stray inactive never paints the cover',
    (tester) async {
      await _pump(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_cover(), findsNothing);
      expect(find.text('form'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'iOS: covers while backgrounding, uncovers on resume',
    (tester) async {
      await _pump(tester);
      expect(_cover(), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_cover(), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(_cover(), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
