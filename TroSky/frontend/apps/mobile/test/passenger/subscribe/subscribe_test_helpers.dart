import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/favourites/application/favourites_providers.dart';
import 'package:mobile/passenger/subscribe/application/subscribe_providers.dart';
import 'package:mobile/passenger/subscribe/data/subscription_repository.dart';
import 'package:mobile/passenger/subscribe/presentation/subscribe_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

class RecordingTelemetry implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

FavouritePlaceResponse place(FavouritePlaceKind kind, String name) =>
    FavouritePlaceResponse(
      id: kind.wire,
      kind: kind,
      label: kind == FavouritePlaceKind.home ? 'Home' : 'Work',
      latitude: 5.6,
      longitude: -0.2,
      stopName: name,
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
    );

final List<FavouritePlaceResponse> designPlaces = [
  place(FavouritePlaceKind.home, 'Madina Junction, Accra'),
  place(FavouritePlaceKind.work, 'Airport Hills, Accra'),
];

/// Subscribe alone, under a router with the routes it pushes to.
Widget subscribeHost({
  required SubscriptionRepository repo,
  List<FavouritePlaceResponse>? places,
  Future<Result<List<FavouritePlaceResponse>>> Function()? placesLoader,
  TelemetryService? telemetry,
}) {
  final router = GoRouter(
    initialLocation: '/home/sub',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Home')),
        routes: [
          GoRoute(
            path: 'sub',
            name: AppRoute.subscribe.name,
            builder: (_, _) => const SubscribeScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/fav',
        name: AppRoute.favouriteRoutes.name,
        builder: (_, _) => const Scaffold(body: Text('Favourites')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      subscriptionRepositoryProvider.overrideWithValue(repo),
      favouritePlacesProvider.overrideWith(
        (ref) =>
            placesLoader?.call() ?? Future.value(Ok(places ?? designPlaces)),
      ),
      if (telemetry != null) telemetryProvider.overrideWithValue(telemetry),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
    ),
  );
}
