// Widget tests for P-17. Uses an in-memory FakePaymentRepository instead
// of real HTTP, so it runs offline and deterministic.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/wallet/presentation/wallet_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

class _FakeRepo implements PaymentRepository {
  _FakeRepo({this.methodsResult, this.transactionsResult});

  Result<List<PaymentMethodResponse>>? methodsResult;
  Result<Paginated<WalletTransactionResponse>>? transactionsResult;

  final List<(String id, PaymentMethodUpdateRequest r)> updates = [];
  final List<String> deletes = [];
  bool deleteFails = false;

  @override
  Future<Result<PaymentOptionsResponse>> options(String bookingId) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<List<PaymentMethodResponse>>> methods() async =>
      methodsResult ?? const Ok([]);

  @override
  Future<Result<Paginated<WalletTransactionResponse>>> transactions({
    WalletReferenceType? referenceType,
    int limit = 20,
    int offset = 0,
  }) async =>
      transactionsResult ??
      Ok(Paginated(items: const [], total: 0, limit: limit, offset: offset));

  @override
  Future<Result<PaymentMethodResponse>> updateMethod(
    String methodId,
    PaymentMethodUpdateRequest request,
  ) async {
    updates.add((methodId, request));
    return Err(const NetworkFailure());
  }

  @override
  Future<Result<void>> deleteMethod(String methodId) async {
    deletes.add(methodId);
    if (deleteFails) return const Err(NetworkFailure());
    if (methodsResult case Ok(:final value)) {
      methodsResult = Ok([
        for (final m in value)
          if (m.id != methodId) m,
      ]);
    }
    return const Ok(null);
  }

  // Unused by P-17 tests.
  @override
  Future<Result<PaymentResponse>> pay(
    String bookingId,
    PayBookingRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> sync(String paymentId) async =>
      const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> get(String paymentId) async {
    gets.add(paymentId);
    return getResult ?? const Err(NetworkFailure());
  }

  final List<String> gets = [];
  Result<PaymentResponse>? getResult;

  @override
  Future<Result<Paginated<PaymentResponse>>> list({
    int limit = 20,
    int offset = 0,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<PaymentResponse>> topUpWallet(
    WalletTopupRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<WalletResponse>> wallet() async =>
      walletResult ?? const Err(NetworkFailure());

  Result<WalletResponse>? walletResult;

  final List<PaymentMethodCreateRequest> adds = [];

  @override
  Future<Result<PaymentMethodResponse>> addMethod(
    PaymentMethodCreateRequest request,
  ) async {
    adds.add(request);
    return const Err(NetworkFailure());
  }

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

PaymentMethodResponse _method({
  required String id,
  required PaymentChannel channel,
  required bool isDefault,
  String masked = '024 *** 8821',
}) => PaymentMethodResponse(
  id: id,
  channel: channel,
  maskedNumber: masked,
  label: null,
  isDefault: isDefault,
  createdAt: DateTime.utc(2026, 11, 1),
);

WalletTransactionResponse _txn({
  required String id,
  required WalletReferenceType ref,
  required WalletEntryType entry,
  String amount = '11.50',
  DateTime? at,
}) => WalletTransactionResponse(
  id: id,
  entryType: entry,
  amount: amount,
  balanceAfter: '0.00',
  referenceType: ref,
  referenceId: null,
  description: 'Row $id',
  createdAt: at ?? DateTime.utc(2026, 11, 18, 7, 15),
);

Widget _host({required _FakeRepo repo, TelemetryService? telemetry}) =>
    ProviderScope(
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
        supportedLocales: const [Locale('en')],
        home: const WalletScreen(),
      ),
    );

void main() {
  group('payment methods (owner\'s phone test, 17 Dec 2026)', () {
    Future<_FakeRepo> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _FakeRepo(
        methodsResult: Ok([
          _method(id: 'm1', channel: PaymentChannel.mtnMomo, isDefault: true),
          _method(
            id: 'm2',
            channel: PaymentChannel.mtnMomo,
            isDefault: false,
            masked: '055 *** 7733',
          ),
        ]),
      );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('Remove takes the number off the list straight away', (
      tester,
    ) async {
      final repo = await open(tester);
      await tester.tap(find.text('055 *** 7733'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      // It asks first (audit 04, P1 #15).
      expect(find.text('Remove this number?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('walletRemoveConfirm')));
      await tester.pumpAndSettle();
      expect(repo.deletes, ['m2']);
      expect(find.text('055 *** 7733'), findsNothing);
      expect(find.text('024 *** 8821'), findsOneWidget);
    });

    testWidgets('a failed Set as default says why', (tester) async {
      await open(tester);
      await tester.tap(find.text('055 *** 7733'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set as default'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
    });

    Future<void> openMomoForm(WidgetTester tester) async {
      await tester.tap(find.text('+ Add method'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MTN MoMo').last);
      await tester.pumpAndSettle();
    }

    testWidgets('each network shows its own logo; Telecel and Visa wait', (
      tester,
    ) async {
      await open(tester);
      // The saved numbers are MTN MoMo: the MoMo logo, not a letter tile.
      expect(find.byType(TroskyPaymentBrandLogo), findsNWidgets(2));
      expect(find.text('M'), findsNothing);
      await tester.tap(find.text('+ Add method'));
      await tester.pumpAndSettle();
      for (final brand in PaymentBrand.values) {
        expect(
          find.byWidgetPredicate(
            (w) => w is TroskyPaymentBrandLogo && w.brand == brand,
          ),
          findsAtLeastNWidgets(1),
        );
      }
      expect(find.text('Coming soon'), findsNWidgets(2));
    });

    testWidgets('screen readers can pick MTN MoMo; the others say why not', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      await tester.tap(find.text('+ Add method'));
      await tester.pumpAndSettle();
      Finder row(String label) => find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label,
      );
      expect(
        tester.getSemantics(row('MTN MoMo')),
        matchesSemantics(
          label: 'MTN MoMo',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      for (final name in ['Telecel Cash', 'Visa Debit']) {
        expect(
          tester.getSemantics(row('$name, Coming soon')),
          matchesSemantics(
            label: '$name, Coming soon',
            isButton: true,
            hasEnabledState: true,
          ),
        );
      }
      handle.dispose();
    });

    testWidgets('a number that is not valid is refused with a reason', (
      tester,
    ) async {
      final repo = await open(tester);
      await openMomoForm(tester);
      await tester.enterText(find.byType(TextField), '024 12');
      await tester.tap(find.text('+ Add method').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('valid Ghana mobile number'), findsOneWidget);
      expect(repo.adds, isEmpty);
    });

    testWidgets('a Telecel number: warned first, then Add anyway saves it', (
      tester,
    ) async {
      final repo = await open(tester);
      await openMomoForm(tester);
      await tester.enterText(find.byType(TextField), '020 123 4567');
      await tester.tap(find.text('+ Add method').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('looks like a Telecel Cash number'),
        findsOneWidget,
      );
      expect(repo.adds, isEmpty);

      await tester.tap(find.text('Add anyway'));
      await tester.pumpAndSettle();
      expect(repo.adds.single.phoneNumber, '+233201234567');
      expect(repo.adds.single.channel, PaymentChannel.mtnMomo);
      // The fake refuses it: the reason shows in the form.
      expect(find.byType(TextField), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration!.errorText, isNotNull);
    });

    testWidgets('a landline is not a mobile money number', (tester) async {
      final repo = await open(tester);
      await openMomoForm(tester);
      await tester.enterText(find.byType(TextField), '030 212 3456');
      await tester.tap(find.text('+ Add method').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('valid Ghana mobile number'), findsOneWidget);
      expect(repo.adds, isEmpty);
    });

    testWidgets('the other-network note fits at 1.3x text on 360 px', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      await openMomoForm(tester);
      await tester.enterText(find.byType(TextField), '0261234567');
      await tester.tap(find.text('+ Add method').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('AirtelTigo'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed Remove says why and keeps the number', (
      tester,
    ) async {
      final repo = await open(tester);
      repo.deleteFails = true;
      await tester.tap(find.text('055 *** 7733'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      // It asks first (audit 04, P1 #15).
      expect(find.text('Remove this number?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('walletRemoveConfirm')));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('055 *** 7733'), findsOneWidget);
    });

    testWidgets('an MTN number is sent without a warning', (tester) async {
      final repo = await open(tester);
      await openMomoForm(tester);
      await tester.enterText(find.byType(TextField), '0541234567');
      await tester.tap(find.text('+ Add method').last);
      await tester.pumpAndSettle();
      expect(find.text('Add anyway'), findsNothing);
      expect(repo.adds.single.phoneNumber, '+233541234567');
    });
  });

  testWidgets('the navy header fills the status bar', (tester) async {
    // Owner's phone test, 16 Dec 2026: a light strip sat above it.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        repo: _FakeRepo(
          methodsResult: const Ok([]),
          transactionsResult: const Ok(
            Paginated(items: [], total: 0, limit: 5, offset: 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final header = find.byKey(const Key('walletHeader'));
    expect(tester.getTopLeft(header).dy, 0);
    expect(tester.getTopLeft(find.text('Wallet')).dy, greaterThan(24));
  });

  testWidgets('P-17 renders header + methods + transactions from fixtures', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = _FakeRepo(
      methodsResult: Ok([
        _method(
          id: 'm1',
          channel: PaymentChannel.mtnMomo,
          isDefault: true,
          masked: '024 *** 8821',
        ),
        _method(
          id: 'm2',
          channel: PaymentChannel.mtnMomo,
          isDefault: false,
          masked: '055 *** 7733',
        ),
      ]),
      transactionsResult: Ok(
        Paginated(
          items: [
            _txn(
              id: 't1',
              ref: WalletReferenceType.walletTopup,
              entry: WalletEntryType.credit,
              amount: '50.00',
            ),
            _txn(
              id: 't2',
              ref: WalletReferenceType.bookingPayment,
              entry: WalletEntryType.debit,
              amount: '11.50',
            ),
          ],
          total: 2,
          limit: 5,
          offset: 0,
        ),
      ),
    );
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    // Header
    expect(find.text('Wallet'), findsOneWidget);
    // Methods card
    expect(find.text('Payment Methods'), findsOneWidget);
    expect(find.text('024 *** 8821'), findsOneWidget);
    expect(find.text('055 *** 7733'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('+ Add method'), findsOneWidget);
    // Transactions card
    expect(find.text('Recent Transactions'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('Row t1'), findsOneWidget);
    expect(find.text('Row t2'), findsOneWidget);
  });

  testWidgets('Show more stays under a filter with no match yet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Paginated<WalletTransactionResponse> page(
      String id,
      WalletReferenceType r,
    ) => Paginated(
      items: [_txn(id: id, ref: r, entry: WalletEntryType.credit)],
      total: 2,
      limit: 50,
      offset: 0,
    );
    final repo = _FakeRepo(
      methodsResult: const Ok([]),
      transactionsResult: Ok(page('t1', WalletReferenceType.walletTopup)),
    );
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refunds'));
    await tester.pumpAndSettle();
    expect(find.text('Show more'), findsOneWidget);
    repo.transactionsResult = Ok(page('t2', WalletReferenceType.refund));
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text('Show more'), findsNothing);
    expect(find.textContaining('11.50'), findsOneWidget);
  });

  testWidgets('See all / See less toggles the expanded list and filter chips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final telemetry = _RecordingTelemetry();
    final repo = _FakeRepo(
      methodsResult: const Ok([]),
      transactionsResult: Ok(
        Paginated(
          items: [
            _txn(
              id: 't1',
              ref: WalletReferenceType.walletTopup,
              entry: WalletEntryType.credit,
            ),
          ],
          total: 1,
          limit: 5,
          offset: 0,
        ),
      ),
    );
    await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Top-ups', skipOffstage: false), findsOneWidget);
    expect(find.text('Trips', skipOffstage: false), findsOneWidget);
    expect(find.text('Refunds', skipOffstage: false), findsOneWidget);
    expect(find.text('See less'), findsOneWidget);
    expect(
      telemetry.events.any((e) => e.name == 'wallet_transactions_expanded'),
      isTrue,
    );
    await tester.tap(find.text('See less'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsNothing);
  });

  testWidgets(
    'Tapping non-default method opens sheet; Set as default calls updateMethod',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final telemetry = _RecordingTelemetry();
      final repo = _FakeRepo(
        methodsResult: Ok([
          _method(
            id: 'm1',
            channel: PaymentChannel.mtnMomo,
            isDefault: false,
            masked: '024 *** 8821',
          ),
        ]),
      );
      await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
      await tester.pumpAndSettle();
      await tester.tap(find.text('024 *** 8821'));
      await tester.pumpAndSettle();
      expect(find.text('Set as default'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      await tester.tap(find.text('Set as default'));
      await tester.pumpAndSettle();
      expect(repo.updates.length, 1);
      expect(repo.updates.single.$1, 'm1');
      expect(repo.updates.single.$2.isDefault, true);
      expect(
        telemetry.events.any((e) => e.name == 'wallet_payment_method_tapped'),
        isTrue,
      );
    },
  );

  testWidgets(
    'Add method picker: MoMo pickable; Telecel/Visa disabled with Coming soon',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _FakeRepo(methodsResult: const Ok([]));
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add method'));
      await tester.pumpAndSettle();
      expect(find.text('MTN MoMo'), findsOneWidget);
      expect(find.text('Telecel Cash'), findsOneWidget);
      expect(find.text('Visa Debit'), findsOneWidget);
      expect(find.text('Coming soon'), findsNWidgets(2));
    },
  );

  group('balance (audit 04, P0 #2)', () {
    void big(WidgetTester tester) {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('shows the balance from GET /wallet', (tester) async {
      big(tester);
      final semantics = tester.ensureSemantics();
      final repo = _FakeRepo()
        ..walletResult = const Ok(
          WalletResponse(balance: '42.50', currency: 'GHS'),
        );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      expect(find.text('Wallet balance'), findsOneWidget);
      expect(find.text('₵42.50'), findsOneWidget);
      expect(find.bySemanticsLabel('Wallet balance, ₵42.50'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a failed balance says so and retries', (tester) async {
      big(tester);
      final repo = _FakeRepo();
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load your balance."), findsOneWidget);
      repo.walletResult = const Ok(
        WalletResponse(balance: '5.00', currency: 'GHS'),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('walletBalanceCard')),
          matching: find.text('Retry'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₵5.00'), findsOneWidget);
    });

    testWidgets('Top up with no number saved asks for one first', (
      tester,
    ) async {
      big(tester);
      final telemetry = _RecordingTelemetry();
      final repo = _FakeRepo()
        ..walletResult = const Ok(
          WalletResponse(balance: '0.00', currency: 'GHS'),
        );
      await tester.pumpWidget(_host(repo: repo, telemetry: telemetry));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walletTopUpButton')));
      await tester.pumpAndSettle();
      expect(find.text('Add a payment method'), findsOneWidget);
      expect(
        telemetry.events.map((e) => e.name),
        contains('wallet_topup_tapped'),
      );
    });

    testWidgets('Top up when numbers fail to load says why, not "add one"', (
      tester,
    ) async {
      big(tester);
      final repo = _FakeRepo()
        ..walletResult = const Ok(
          WalletResponse(balance: '0.00', currency: 'GHS'),
        )
        ..methodsResult = const Err(NetworkFailure());
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walletTopUpButton')));
      await tester.pumpAndSettle();
      expect(find.text('Add a payment method'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('payment method removal asks first (audit 04, P1 #15)', () {
    testWidgets('Keep it leaves the number alone', (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _FakeRepo(
        methodsResult: Ok([
          _method(id: 'm1', channel: PaymentChannel.mtnMomo, isDefault: true),
          _method(
            id: 'm2',
            channel: PaymentChannel.mtnMomo,
            isDefault: false,
            masked: '055 *** 7733',
          ),
        ]),
      );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('055 *** 7733'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(repo.deletes, isEmpty);
    });
  });

  group('View trip (audit 04, P1 #14)', () {
    testWidgets('looks up the payment and says when it has no trip', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo =
          _FakeRepo(
              transactionsResult: Ok(
                Paginated(
                  items: [
                    _txn(
                      id: 't1',
                      ref: WalletReferenceType.bookingPayment,
                      entry: WalletEntryType.debit,
                    ).copyWith(referenceId: 'p1'),
                  ],
                  total: 1,
                  limit: 5,
                  offset: 0,
                ),
              ),
            )
            ..getResult = Ok(
              PaymentResponse(
                id: 'p1',
                purpose: PaymentPurpose.bookingPayment,
                channel: PaymentChannel.wallet,
                status: PaymentStatus.successful,
                amount: '11.50',
                currency: 'GHS',
                refundedAmount: '0.00',
                createdAt: DateTime.utc(2026, 11, 18),
              ),
            );
      await tester.pumpWidget(_host(repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Row t1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walletViewTrip')));
      await tester.pumpAndSettle();
      expect(repo.gets, ['p1']);
      expect(
        find.text("We couldn't find the trip for this payment."),
        findsOneWidget,
      );
    });
  });

  // Derived P-17 with the balance card (decision 50): saved to
  // design/P-17/derived/ for the owner's approval. Generated on Windows.
  testWidgets('P-17 with the balance card, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo =
        _FakeRepo(
            methodsResult: Ok([
              _method(
                id: 'm1',
                channel: PaymentChannel.mtnMomo,
                isDefault: true,
                masked: '055 *** 8821',
              ),
              _method(
                id: 'm2',
                channel: PaymentChannel.telecelCash,
                isDefault: false,
                masked: '027 *** 4411',
              ),
            ]),
            transactionsResult: Ok(
              Paginated(
                items: [
                  _txn(
                    id: '1',
                    ref: WalletReferenceType.bookingPayment,
                    entry: WalletEntryType.debit,
                  ).copyWith(description: 'Madina → Circle'),
                  _txn(
                    id: '2',
                    ref: WalletReferenceType.walletTopup,
                    entry: WalletEntryType.credit,
                    amount: '50.00',
                    at: DateTime.utc(2026, 11, 17, 18, 2),
                  ).copyWith(description: 'MTN MoMo top-up'),
                ],
                total: 2,
                limit: 5,
                offset: 0,
              ),
            ),
          )
          ..walletResult = const Ok(
            WalletResponse(balance: '42.50', currency: 'GHS'),
          );
    await tester.pumpWidget(_host(repo: repo));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    debugDisableShadows = false;
    try {
      await expectLater(
        find.byType(WalletScreen),
        matchesGoldenFile('goldens/wallet_balance_390.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, tags: ['golden']);

  // The balance card's failed state, for design review (decision 50
  // follow-up).
  testWidgets('P-17 balance failed, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(repo: _FakeRepo()));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    debugDisableShadows = false;
    try {
      await expectLater(
        find.byType(WalletScreen),
        matchesGoldenFile('goldens/wallet_balance_failed_390.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, tags: ['golden']);
}
