// Widget tests for P-18. Replaces the live PaymentRepository with a
// fake so the screen can submit without touching the network.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/wallet/domain/wallet_args.dart';
import 'package:mobile/passenger/wallet/presentation/top_up_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _FakeRepo implements PaymentRepository {
  final List<(WalletTopupRequest req, String key)> topupCalls = [];

  @override
  Future<Result<PaymentOptionsResponse>> options(String bookingId) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> topUpWallet(
    WalletTopupRequest request, {
    required String idempotencyKey,
  }) async {
    topupCalls.add((request, idempotencyKey));
    if (topupResults.isNotEmpty) return topupResults.removeAt(0);
    return Err(const NetworkFailure(message: 'offline'));
  }

  /// Answers for the next top-ups, in order; then "offline".
  final List<Result<PaymentResponse>> topupResults = [];

  /// Answers for the next syncs, in order; then the last one again.
  final List<Result<PaymentResponse>> syncResults = [];

  @override
  Future<Result<PaymentMethodResponse>> addMethod(
    PaymentMethodCreateRequest request,
  ) async => const Err(NetworkFailure());

  @override
  Future<Result<void>> deleteMethod(String methodId) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<Paginated<PaymentResponse>>> list({
    int limit = 20,
    int offset = 0,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<List<PaymentMethodResponse>>> methods() async =>
      const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> pay(
    String bookingId,
    PayBookingRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> sync(String paymentId) async {
    if (syncResults.isEmpty) return const Err(NetworkFailure());
    return syncResults.length == 1
        ? syncResults.first
        : syncResults.removeAt(0);
  }

  @override
  Future<Result<PaymentResponse>> get(String paymentId) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<Paginated<WalletTransactionResponse>>> transactions({
    WalletReferenceType? referenceType,
    int limit = 20,
    int offset = 0,
  }) async =>
      Ok(Paginated(items: const [], total: 0, limit: limit, offset: offset));

  @override
  Future<Result<PaymentMethodResponse>> updateMethod(
    String methodId,
    PaymentMethodUpdateRequest request,
  ) async => const Err(NetworkFailure());

  @override
  Future<Result<WalletResponse>> wallet() async => const Err(NetworkFailure());

  @override
  Future<Result<WithdrawalResponse>> requestWithdrawal(
    RequestWithdrawalRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<PayoutNumberCodeResponse>> sendPayoutNumberCode({
    required PaymentChannel channel,
    required String phoneNumber,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<PaymentMethodResponse>> confirmPayoutNumber({
    required PaymentChannel channel,
    required String phoneNumber,
    required String code,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<Paginated<HeldEarningResponse>>> heldEarnings({
    int limit = 50,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<Paginated<WithdrawalResponse>>> withdrawals({
    int limit = 20,
    int offset = 0,
  }) async =>
      Ok(Paginated(items: const [], total: 0, limit: limit, offset: offset));
}

class _RecordingTelemetry implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

PaymentResponse _payment(PaymentStatus status) => PaymentResponse(
  id: 'p1',
  purpose: PaymentPurpose.walletTopup,
  channel: PaymentChannel.mtnMomo,
  status: status,
  amount: '100.00',
  currency: 'GHS',
  refundedAmount: '0.00',
  failureReason: status == PaymentStatus.failed ? 'declined' : null,
  createdAt: DateTime.utc(2026, 12, 21),
);

PaymentMethodResponse _method({
  PaymentChannel channel = PaymentChannel.mtnMomo,
}) => PaymentMethodResponse(
  id: 'm1',
  channel: channel,
  maskedNumber: '024 *** 8821',
  label: null,
  isDefault: true,
  createdAt: DateTime.utc(2026, 11, 1),
);

Widget _host({
  required _FakeRepo repo,
  TelemetryService? telemetry,
  PaymentChannel channel = PaymentChannel.mtnMomo,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [
    paymentRepositoryProvider.overrideWithValue(repo),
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
    supportedLocales: [locale],
    home: TopUpScreen(
      args: TopUpArgs(method: _method(channel: channel)),
    ),
  ),
);

void main() {
  testWidgets('preset chip updates button label to that amount', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final telemetry = _RecordingTelemetry();
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text('₵50.00'));
    await tester.pumpAndSettle();
    expect(find.text('Top up ₵50.00'), findsOneWidget);
    expect(
      telemetry.events.any((e) => e.name == 'wallet_topup_preset_picked'),
      isTrue,
    );
  });

  testWidgets('invalid custom amount shows localized error', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0.5'); // Below min
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top up ₵0.00')); // CTA for invalid
    await tester.pumpAndSettle();
    expect(find.textContaining('between'), findsOneWidget);
    expect(repo.topupCalls, isEmpty);
  });

  testWidgets('French: "10,50" typed is 10,50 ₵, not 1 050 ₵ (decision 88)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // As DateLanguageDelegate does in the app.
    Intl.defaultLocale = 'fr';
    addTearDown(() => Intl.defaultLocale = null);
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo: repo, locale: const Locale('fr')));
    await tester.pumpAndSettle();
    // Read as 1.000: refused, never sent as another sum.
    await tester.enterText(find.byType(TextField), '1,000');
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TroskyButton, 'Recharger 0,00\u00A0₵'),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('compris entre 1\u00A0₵ et 1\u00A0000\u00A0₵'),
      findsOneWidget,
    );
    expect(repo.topupCalls, isEmpty);

    await tester.enterText(find.byType(TextField), '10,50');
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TroskyButton, 'Recharger 10,50\u00A0₵'),
    );
    await tester.pump();
    expect(repo.topupCalls.single.$1.amount, '10.50');
  });

  testWidgets('Submit calls repository with the idempotency key and amount', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final telemetry = _RecordingTelemetry();
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top up ₵100.00'));
    await tester.pump();
    expect(repo.topupCalls.length, 1);
    final (req, key) = repo.topupCalls.single;
    expect(req.amount, '100.00');
    expect(req.paymentMethodId, 'm1');
    expect(key, isNotEmpty);
    expect(
      telemetry.events.any((e) => e.name == 'wallet_topup_submitted'),
      isTrue,
    );
  });

  group('idempotency key (audit 04, P0 #3)', () {
    void big(WidgetTester tester) {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('a network retry resends the same key', (tester) async {
      big(tester);
      final repo = _FakeRepo();
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵100.00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls, hasLength(2));
      expect(repo.topupCalls[1].$2, repo.topupCalls[0].$2);
    });

    testWidgets('a refused request gets a new key on retry', (tester) async {
      big(tester);
      final repo = _FakeRepo()
        ..topupResults.add(
          const Err(
            ValidationFailure(
              code: 'VALIDATION_ERROR',
              message: 'Amount too high.',
            ),
          ),
        );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵100.00'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('topUpFailure')), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls[1].$2, isNot(repo.topupCalls[0].$2));
    });

    testWidgets('a declined MoMo payment gets a new key on retry', (
      tester,
    ) async {
      big(tester);
      final repo = _FakeRepo()
        ..topupResults.add(Ok(_payment(PaymentStatus.processing)))
        ..syncResults.add(Ok(_payment(PaymentStatus.failed)));
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵100.00'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Top up failed. Try again.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls[1].$2, isNot(repo.topupCalls[0].$2));
    });

    testWidgets('after a network failure the amount stays fixed', (
      tester,
    ) async {
      big(tester);
      final repo = _FakeRepo();
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵100.00'));
      await tester.pumpAndSettle();
      // The request may have reached the server: a new amount would mean a
      // new key and a second MoMo prompt, so the amount can't change.
      expect(find.textContaining('same amount'), findsOneWidget);
      await tester.tap(find.text('₵50.00'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '60');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls[1].$1.amount, '100.00');
      expect(repo.topupCalls[1].$2, repo.topupCalls[0].$2);
    });

    testWidgets('after a refusal, a new amount starts a new attempt', (
      tester,
    ) async {
      big(tester);
      final repo = _FakeRepo()
        ..topupResults.add(
          const Err(
            ValidationFailure(
              code: 'VALIDATION_ERROR',
              message: 'Amount too high.',
            ),
          ),
        );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵100.00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('₵50.00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵50.00'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls[1].$1.amount, '50.00');
      expect(repo.topupCalls[1].$2, isNot(repo.topupCalls[0].$2));
    });

    testWidgets('amounts are sent exactly, without float rounding', (
      tester,
    ) async {
      big(tester);
      final repo = _FakeRepo();
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '10.1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top up ₵10.10'));
      await tester.pumpAndSettle();
      expect(repo.topupCalls.single.$1.amount, '10.10');
    });
  });

  testWidgets('a slow MoMo approval is "still waiting", not "failed" '
      '(audit 04, P1 #13)', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final telemetry = _RecordingTelemetry();
    final repo = _FakeRepo()
      ..topupResults.add(Ok(_payment(PaymentStatus.processing)))
      ..syncResults.add(Ok(_payment(PaymentStatus.processing)));
    await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top up ₵100.00'));
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('topUpStillWaiting')), findsOneWidget);
    expect(find.text('Top up failed. Try again.'), findsNothing);
    expect(find.text('Retry'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    expect(
      telemetry.events.map((e) => e.name),
      contains('wallet_topup_pending'),
    );
  });

  testWidgets('the method card shows the method\'s own network '
      '(audit 04, P1 #12)', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(repo: _FakeRepo(), channel: PaymentChannel.telecelCash),
    );
    await tester.pumpAndSettle();
    expect(find.text('Telecel Cash'), findsOneWidget);
    expect(find.text('MTN MoMo'), findsNothing);
  });

  // Derived P-18 "still waiting" state: saved to design/P-18/derived/.
  testWidgets('P-18 still waiting for MoMo, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeRepo()
      ..topupResults.add(Ok(_payment(PaymentStatus.processing)))
      ..syncResults.add(Ok(_payment(PaymentStatus.processing)));
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top up ₵100.00'));
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TopUpScreen),
      matchesGoldenFile('goldens/top_up_still_waiting_390.png'),
    );
  }, tags: ['golden']);

  // The other P-18 states, for design review (decision 50 follow-up).
  Future<void> topUpGolden(WidgetTester tester, String name) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TopUpScreen),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('P-18 start, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(repo: _FakeRepo()));
    await tester.pumpAndSettle();
    await topUpGolden(tester, 'top_up_start_390');
  }, tags: ['golden']);

  testWidgets('P-18 refused, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeRepo()
      ..topupResults.add(
        const Err(
          ValidationFailure(
            code: 'VALIDATION_ERROR',
            message: 'Amount too high.',
          ),
        ),
      );
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top up ₵100.00'));
    await tester.pumpAndSettle();
    await topUpGolden(tester, 'top_up_refused_390');
  }, tags: ['golden']);
}
