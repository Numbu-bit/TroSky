import 'dart:async';
import 'dart:convert';

import 'package:fleet_web/app/fleet_app.dart';
import 'package:fleet_web/app/providers.dart';
import 'package:fleet_web/app/telemetry.dart';
import 'package:fleet_web/app/web_session.dart';
import 'package:fleet_web/overview/fleet_map.dart';
import 'package:fleet_web/vehicles/document_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';

/// Records what the app emits.
class FakeTelemetry implements TelemetryService {
  final List<TelemetryEvent> events = [];

  List<String> get names => [for (final e in events) e.name];

  @override
  void emit(TelemetryEvent event) {
    // Every event must pass the schema, as it would in the app.
    expect(event.sanitised, isNotNull, reason: event.name);
    events.add(event);
  }
}

/// Hands back [next] once.
class FakePicker implements DocumentPicker {
  PickedDocument? next;

  /// Open while a big photo is made smaller.
  Completer<void>? preparing;

  @override
  Future<PickedDocument?> pick({void Function()? onPreparing}) async {
    if (preparing case final preparing?) {
      onPreparing?.call();
      await preparing.future;
    }
    return next;
  }
}

/// 10:00 in Accra (UTC) on the day the fleet app was built.
final fixedNow = DateTime.utc(2026, 12, 15, 10);

const desktop = Size(1280, 800);
const phone = Size(390, 844);

/// The app in mock mode at [size], signed in as [phone] when given. The
/// seeded fleet owner is [MockBackend.fleetOwnerPhone].
Future<({ProviderContainer container, FakeTelemetry telemetry})> pumpFleetApp(
  WidgetTester tester, {
  Size size = desktop,
  String? signInAs,
  double textScale = 1,
  DateTime Function()? clock,
  List<Override> overrides = const [],
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final telemetry = FakeTelemetry();
  final container = ProviderContainer(
    overrides: [
      ...webSessionOverrides(),
      mockLatencyProvider.overrideWithValue(Duration.zero),
      // A fixed time, so "Today, 10:00" and the seeded trips don't move.
      clockProvider.overrideWithValue(clock ?? () => fixedNow),
      mockBackendProvider.overrideWith(
        (ref) => MockBackend(clock: () => fixedNow, platformFeePerSeat: '0.50'),
      ),
      fleetTilesProvider.overrideWithValue(FlatTileProvider.new),
      telemetryProvider.overrideWithValue(telemetry),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionControllerProvider.future);
  if (signInAs != null) {
    final result = await container
        .read(sessionControllerProvider.notifier)
        .signIn(identifier: signInAs, password: MockBackend.seedPassword);
    expect(result.isOk, isTrue);
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const FleetApp()),
  );
  await tester.pumpAndSettle();
  return (container: container, telemetry: telemetry);
}

/// Taps the last widget with [text] and settles.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Opens a page from the sidebar or the tab bar.
Future<void> openPage(WidgetTester tester, String page) async {
  await tester.tap(find.text(page).first);
  await tester.pumpAndSettle();
}

/// The fields of the open dialog (the page behind may have its own).
final dialogField = find.descendant(
  of: find.byType(Dialog),
  matching: find.byType(TextField),
);

/// Map tiles in one flat colour: no network in tests.
class FlatTileProvider extends TileProvider {
  static final MemoryImage _tile = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP49P4lAAWhAstl'
      '7N0JAAAAAElFTkSuQmCC',
    ),
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _tile;
}
