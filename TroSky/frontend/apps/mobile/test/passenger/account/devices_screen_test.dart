// P-21d Devices & sessions (audit 04, P1 #18).

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/application/identity_providers.dart';
import 'package:mobile/passenger/account/presentation/devices_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _Repo implements DeviceSessionRepository {
  _Repo(this.sessions);

  List<DeviceSessionResponse> sessions;
  bool failList = false;
  final Map<String, AppFailure> revokeFailures = {};
  final List<String> revoked = [];

  @override
  Future<Result<List<DeviceSessionResponse>>> list() async =>
      failList ? const Err(NetworkFailure()) : Ok(List.of(sessions));

  @override
  Future<Result<void>> revoke(String sessionId) async {
    revoked.add(sessionId);
    if (revokeFailures[sessionId] case final f?) return Err(f);
    sessions = [
      for (final s in sessions)
        if (s.id != sessionId) s,
    ];
    return const Ok(null);
  }
}

class _Telemetry implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

DeviceSessionResponse _s(
  String id, {
  String? name,
  String? ua,
  bool current = false,
  int daysAgo = 0,
}) => DeviceSessionResponse(
  id: id,
  deviceName: name,
  userAgent: ua,
  createdAt: DateTime.utc(2026, 11, 1),
  lastSeenAt: DateTime.utc(2026, 12, 21, 9).subtract(Duration(days: daysAgo)),
  isCurrent: current,
);

List<DeviceSessionResponse> _three() => [
  _s('old', ua: 'Mozilla/5.0 (Windows NT 10.0) Chrome/131.0', daysAgo: 40),
  _s('me', name: 'Android phone', current: true, daysAgo: 1),
  _s('ios', name: 'iPhone', daysAgo: 2),
];

Widget _host(_Repo repo, {TelemetryService? telemetry}) => ProviderScope(
  overrides: [
    deviceSessionRepositoryProvider.overrideWithValue(repo),
    if (telemetry != null) telemetryProvider.overrideWithValue(telemetry),
  ],
  child: MaterialApp(
    theme: TroskyTheme.light(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: const DevicesScreen(),
  ),
);

Future<void> _open(
  WidgetTester tester,
  _Repo repo, {
  TelemetryService? t,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_host(repo, telemetry: t));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('this phone first, then most recently active; '
      'no Sign out on this phone', (tester) async {
    await _open(tester, _Repo(_three()));
    final ys = [
      for (final label in ['Android phone', 'iPhone', 'Web browser'])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Active now'), findsOneWidget);
    expect(find.byKey(const ValueKey('devicesSignOut-me')), findsNothing);
    expect(find.byKey(const ValueKey('devicesSignOut-ios')), findsOneWidget);
  });

  testWidgets('signing one device out asks first, then removes it', (
    tester,
  ) async {
    final telemetry = _Telemetry();
    final repo = _Repo(_three());
    await _open(tester, repo, t: telemetry);
    await tester.tap(find.byKey(const ValueKey('devicesSignOut-ios')));
    await tester.pumpAndSettle();
    expect(find.text('Sign out iPhone?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('devicesConfirm')));
    await tester.pumpAndSettle();
    expect(repo.revoked, ['ios']);
    expect(find.text('iPhone'), findsNothing);
    expect(find.text('Signed out of 1 device.'), findsOneWidget);
    expect(telemetry.events.map((e) => e.name), contains('devices_signed_out'));
  });

  testWidgets('Cancel signs nothing out', (tester) async {
    final repo = _Repo(_three());
    await _open(tester, repo);
    await tester.tap(find.byKey(const ValueKey('devicesSignOut-ios')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.revoked, isEmpty);
  });

  testWidgets('sign out of all other devices never signs out this phone', (
    tester,
  ) async {
    final repo = _Repo(_three());
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('devicesSignOutOthers')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('devicesConfirm')));
    await tester.pumpAndSettle();
    expect(repo.revoked, unorderedEquals(['ios', 'old']));
    expect(find.text('Signed out of 2 devices.'), findsOneWidget);
    expect(find.byKey(const Key('devicesSignOutOthers')), findsNothing);
  });

  testWidgets('one other device: no "all other devices" button', (
    tester,
  ) async {
    await _open(
      tester,
      _Repo([
        _s('me', name: 'Android phone', current: true),
        _s('ios', name: 'iPhone'),
      ]),
    );
    expect(find.byKey(const Key('devicesSignOutOthers')), findsNothing);
  });

  testWidgets('a device already gone counts as signed out', (tester) async {
    final repo = _Repo(_three())
      ..revokeFailures['ios'] = const NotFoundFailure(
        code: 'NOT_FOUND',
        message: 'Session not found.',
      );
    await _open(tester, repo);
    await tester.tap(find.byKey(const ValueKey('devicesSignOut-ios')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('devicesConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('Signed out of 1 device.'), findsOneWidget);
  });

  testWidgets('a failed load says so and retries', (tester) async {
    final repo = _Repo(_three())..failList = true;
    await _open(tester, repo);
    expect(
      find.text("Couldn't load your devices. Check your connection."),
      findsOneWidget,
    );
    repo.failList = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('This phone'), findsOneWidget);
  });

  testWidgets('360 x 640 at text scale 1.3: no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_host(_Repo(_three())));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('360 wide at text scale 1.3: "Last active" is not cut off', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_host(_Repo(_three())));
    await tester.pumpAndSettle();
    for (final id in ['ios', 'old']) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(ValueKey('devicesDetail-$id')),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: id);
    }
  });

  // Derived P-21d (decision 52): saved to design/P-21d/derived/.
  testWidgets('P-21d Devices & sessions, 390 x 844', (tester) async {
    await _open(tester, _Repo(_three()));
    debugDisableShadows = false;
    try {
      await expectLater(
        find.byType(DevicesScreen),
        matchesGoldenFile('goldens/devices_390.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, tags: ['golden']);

  // The other P-21d states, for design review (decision 52 follow-up).
  for (final (name, repo) in [
    ('devices_error_390', _Repo(_three())..failList = true),
    (
      'devices_only_this_phone_390',
      _Repo([_s('me', name: 'Android phone', current: true)]),
    ),
  ]) {
    testWidgets('P-21d $name', (tester) async {
      await _open(tester, repo);
      debugDisableShadows = false;
      try {
        await expectLater(
          find.byType(DevicesScreen),
          matchesGoldenFile('goldens/$name.png'),
        );
      } finally {
        debugDisableShadows = true;
      }
    }, tags: ['golden']);
  }
}
