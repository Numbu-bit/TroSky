// Widget tests for P-25 Delete account: type-to-confirm gate + password
// required before the CTA enables.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/presentation/delete_account_screen.dart';
import 'package:mobile/passenger/trips/application/trips_providers.dart';
import 'package:mobile/passenger/wallet/application/wallet_providers.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

class _FakeUserRepo implements UserRepository {
  final List<AccountDeletionRequest> deletes = [];
  Result<MessageResponse> result = const Err(
    NetworkFailure(message: 'offline'),
  );

  @override
  Future<Result<MessageResponse>> deleteAccount(
    AccountDeletionRequest request,
  ) async {
    deletes.add(request);
    return result;
  }

  @override
  Future<Result<UserResponse>> getMe() async => const Err(NetworkFailure());
  @override
  Future<Result<List<FavouriteRouteResponse>>> listFavouriteRoutes() async =>
      const Err(NetworkFailure());
  @override
  Future<Result<FavouriteRouteResponse>> addFavouriteRoute(
    FavouriteRouteCreateRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<UserResponse>> updateMe(
    UserProfileUpdateRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<void>> deleteFavouriteRoute(String favouriteId) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<NotificationPreferencesResponse>>
  notificationPreferences() async => const Err(NetworkFailure());
  @override
  Future<Result<NotificationPreferencesResponse>> updateNotificationPreferences(
    NotificationPreferencesUpdateRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<MessageResponse>> changePassword(
    ChangePasswordRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());
  @override
  Future<Result<EmailChangeStartedResponse>> changeEmail(
    ChangeEmailRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());
  @override
  Future<Result<UserResponse>> confirmEmailChange(
    ChangeEmailConfirmRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<List<FavouritePlaceResponse>>> listFavouritePlaces() async =>
      const Ok([]);
  @override
  Future<Result<FavouritePlaceResponse>> addFavouritePlace(
    FavouritePlaceCreateRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<FavouritePlaceResponse>> updateFavouritePlace(
    String placeId,
    FavouritePlaceUpdateRequest request,
  ) async => const Err(NetworkFailure());
  @override
  Future<Result<void>> deleteFavouritePlace(String placeId) async =>
      const Err(NetworkFailure());
}

class _Trips extends TripsController {
  @override
  Future<TripsPage> build(TripsTab tab) async =>
      const TripsPage(bookings: [], total: 2);
}

Widget _host(
  _FakeUserRepo repo, {
  String balance = '0.00',
  bool trips = false,
  AppMode mode = AppMode.passenger,
}) => ProviderScope(
  overrides: [
    userRepositoryProvider.overrideWithValue(repo),
    appModeControllerProvider.overrideWithBuild((ref, _) => mode),
    walletBalanceProvider.overrideWith(
      (ref) async => Ok(WalletResponse(balance: balance, currency: 'GHS')),
    ),
    if (trips)
      tripsControllerProvider(TripsTab.upcoming).overrideWith(_Trips.new)
    else
      tripsControllerProvider(
        TripsTab.upcoming,
      ).overrideWithBuild((ref, _) => const TripsPage(bookings: [], total: 0)),
  ],
  child: MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: const DeleteAccountScreen(),
  ),
);

void main() {
  testWidgets(
    'the CTA is disabled until DELETE is typed and a password is entered',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _FakeUserRepo();
      await tester.pumpWidget(_host(repo));
      await tester.pumpAndSettle();
      // Tap CTA with nothing typed → no-op.
      await tester.tap(find.text('Delete my account'));
      await tester.pumpAndSettle();
      expect(repo.deletes, isEmpty);
      // Type the wrong word → no-op.
      await tester.enterText(find.byType(TextField).at(0), 'delete');
      await tester.enterText(find.byType(TextField).at(1), 'secret');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete my account'));
      await tester.pumpAndSettle();
      expect(repo.deletes, isEmpty);
      // Type the exact word → fires.
      await tester.enterText(find.byType(TextField).at(0), 'DELETE');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete my account'));
      await tester.pumpAndSettle();
      expect(repo.deletes.length, 1);
      expect(repo.deletes.single.password, 'secret');
    },
  );

  testWidgets('warns about money left and trips coming up', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(_FakeUserRepo(), balance: '12.50', trips: true),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Your wallet still has'), findsOneWidget);
    expect(find.textContaining('You have 2 trips coming up'), findsOneWidget);
  });

  testWidgets('no warning when there is nothing to lose', (tester) async {
    await tester.pumpWidget(_host(_FakeUserRepo()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your wallet still has'), findsNothing);
    expect(find.textContaining('coming up'), findsNothing);
  });

  testWidgets('says which problem stopped it', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeUserRepo();
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'DELETE');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(DeleteAccountScreen)),
    );
    expect(find.text(l10n.errorNetwork), findsOneWidget);
    repo.result = const Err(
      UnauthorizedFailure(
        code: 'INVALID_CREDENTIALS',
        message: 'Incorrect password.',
      ),
    );
    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.changePasswordWrongCurrent), findsOneWidget);
    for (final (code, text) in [
      ('DRIVER_HAS_BALANCE', l10n.deleteAccountDriverBalance),
      ('DRIVER_ON_TRIP', l10n.deleteAccountDriverTrip),
      ('ACCOUNT_HAS_BOOKINGS', l10n.deleteAccountOpenBookings),
      ('ACCOUNT_HAS_BALANCE', l10n.deleteAccountDriverPending),
    ]) {
      repo.result = Err(ConflictFailure(code: code, message: ''));
      await tester.tap(find.text('Delete my account'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }
  });

  group('a driver', () {
    Future<void> open(
      WidgetTester tester,
      _FakeUserRepo repo, {
      String balance = '0.00',
      bool trips = false,
    }) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(repo, balance: balance, trips: trips, mode: AppMode.driver),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Spend it'), findsNothing);
    }

    testWidgets('withdraws what can be withdrawn', (tester) async {
      await open(tester, _FakeUserRepo(), balance: '10.00');
      expect(
        find.textContaining('₵10.00 in earnings. Withdraw it'),
        findsOneWidget,
      );
    });

    testWidgets('asks the team for less than the smallest withdrawal', (
      tester,
    ) async {
      await open(tester, _FakeUserRepo(), balance: '9.99');
      expect(
        find.textContaining('₵9.99, less than the smallest withdrawal of ₵10'),
        findsOneWidget,
      );
    });

    testWidgets('is told trips coming up are their own bookings', (
      tester,
    ) async {
      await open(tester, _FakeUserRepo(), trips: true);
      expect(find.textContaining('on 2 trips as a passenger'), findsOneWidget);
      expect(find.textContaining('Withdraw your earnings'), findsOneWidget);
    });

    testWidgets('reads why the server refused from its amounts', (
      tester,
    ) async {
      final repo = _FakeUserRepo();
      await open(tester, repo);
      await tester.enterText(find.byType(TextField).at(0), 'DELETE');
      await tester.enterText(find.byType(TextField).at(1), 'secret');
      for (final (balance, pending, held, text) in [
        ('50.00', '20.00', '0.00', 'in earnings. Withdraw it'),
        ('4.50', '0.00', '0.00', 'less than the smallest withdrawal'),
        ('0.00', '20.00', '0.00', "Your withdrawal hasn't been paid yet"),
        ('0.00', '0.00', '8.00', 'still checking some of your pay'),
      ]) {
        repo.result = Err(
          ConflictFailure(
            code: 'DRIVER_HAS_BALANCE',
            message: '',
            details: {
              'balance': balance,
              'pending_withdrawals': pending,
              'held_earnings': held,
            },
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Delete my account'));
        await tester.pumpAndSettle();
        expect(find.textContaining(text), findsOneWidget);
      }
    });
  });
}
