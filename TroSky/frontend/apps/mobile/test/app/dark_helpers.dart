import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/appearance.dart';
import 'package:mobile/app/trosky_mobile_app.dart';

/// Picks Dark while the app is open, as Profile > Appearance does.
Future<void> goDark(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TroskyMobileApp)),
  );
  await container.read(appearanceProvider.notifier).choose(ThemeMode.dark);
  await tester.pump();
  // The scope redraws in the frame after, and the theme fades over.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}
