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
  Future<Result<WalletResponse>> wallet() async => const Err(NetworkFailure());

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
    RequestWithdrawalRequest request,
  ) async => const Err(NetworkFailure());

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
}
