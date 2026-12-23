import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/demand/application/demand_providers.dart';
import 'package:mobile/passenger/demand/presentation/route_request_screen.dart';
import 'package:mobile/passenger/search/search_prefill.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// Keeps what was sent; the next join or request fails with [failure].
class FakeDemand implements DemandRepository {
  List<WaitingListEntryResponse> waiting = [];
  List<RouteRequestResponse> asked = [];
  AppFailure? failure;
  AppFailure? loadFailure;
  final joins = <JoinWaitingListRequest>[];
  final requests = <RouteRequestCreateRequest>[];
  final left = <String>[];

  @override
  Future<Result<List<WaitingListEntryResponse>>> waitingList() async =>
      Ok(List.of(waiting));

  @override
  Future<Result<WaitingListEntryResponse>> joinWaitingList(
    JoinWaitingListRequest request,
  ) async {
    joins.add(request);
    if (failure case final failure?) return Err(failure);
    final entry = waitingEntry(seats: request.seats);
    waiting.add(entry);
    return Ok(entry);
  }

  @override
  Future<Result<void>> leaveWaitingList(String entryId) async {
    left.add(entryId);
    waiting.removeWhere((entry) => entry.id == entryId);
    return const Ok(null);
  }

  @override
  Future<Result<List<RouteRequestResponse>>> routeRequests() async =>
      switch (loadFailure) {
        final failure? => Err(failure),
        null => Ok(List.of(asked)),
      };

  @override
  Future<Result<RouteRequestResponse>> requestRoute(
    RouteRequestCreateRequest request,
  ) async {
    requests.add(request);
    if (failure case final failure?) return Err(failure);
    final made = routeRequest(
      from: request.originName,
      to: request.destinationName,
    );
    asked.insert(0, made);
    return Ok(made);
  }
}

/// Madina to Circle on 23 December, for the fake clock of [pumpDemand].
WaitingListEntryResponse waitingEntry({
  int seats = 1,
  int peopleAhead = 2,
  WaitingStatus status = WaitingStatus.waiting,
  DateTime? offeredUntil,
}) => WaitingListEntryResponse(
  id: 'entry-1',
  status: status,
  originStopId: 'madina',
  originStopName: 'Madina',
  destinationStopId: 'circle',
  destinationStopName: 'Circle',
  travelDate: '2026-12-23',
  wantedFrom: DateTime.utc(2026, 12, 23, 9),
  wantedUntil: DateTime.utc(2026, 12, 23, 23, 59),
  seats: seats,
  peopleAhead: peopleAhead,
  offerExpiresAt: offeredUntil,
);

RouteRequestResponse routeRequest({
  String from = 'Tema',
  String to = 'Aburi',
  RouteRequestStatus status = RouteRequestStatus.open,
}) => RouteRequestResponse(
  id: 'request-$from-$to',
  originName: from,
  destinationName: to,
  status: status,
);

class _SignedIn extends SessionController {
  @override
  Future<SessionState> build() async => SessionAuthenticated(
    UserResponse(
      id: 'user-1',
      phoneNumber: '+233244000101',
      isActive: true,
      phoneVerified: true,
      emailVerified: false,
      roles: const ['passenger'],
      createdAt: DateTime.utc(2026),
    ),
  );
}

/// Where the screens under test lead: what Search and Ask for a route were
/// opened with.
class Opened {
  SearchPrefill? search;
  RouteRequestArgs? routeRequest;
}

/// [child] on a phone at 09:00 on 23 December 2026, as a signed-in passenger.
Future<Opened> pumpDemand(
  WidgetTester tester,
  FakeDemand demand,
  Widget child, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final opened = Opened();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => child),
      GoRoute(
        path: AppRoute.search.path,
        name: AppRoute.search.name,
        builder: (_, state) {
          opened.search = state.extra! as SearchPrefill;
          return const Text('search');
        },
      ),
      GoRoute(
        path: AppRoute.routeRequest.path,
        name: AppRoute.routeRequest.name,
        builder: (_, state) {
          opened.routeRequest = state.extra! as RouteRequestArgs;
          return RouteRequestScreen(args: opened.routeRequest!);
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demandRepositoryProvider.overrideWithValue(demand),
        sessionControllerProvider.overrideWith(_SignedIn.new),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 23, 9)),
      ],
      child: MaterialApp.router(
        theme: TroskyTheme.light(),
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}
