import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../account/account_screen.dart';
import '../alerts/alerts_screen.dart';
import '../auth/code_sign_in_screen.dart';
import '../auth/forgot_password_screen.dart';
import '../auth/sign_in_screen.dart';
import '../drivers/drivers_screen.dart';
import '../earnings/earnings_screen.dart';
import '../onboarding/company_setup_screen.dart';
import '../overview/overview_screen.dart';
import '../shell/fleet_shell.dart';
import '../shell/starting_screen.dart';
import '../vehicles/vehicle_screen.dart';
import '../vehicles/vehicles_screen.dart';

part 'routes.g.dart';

enum FleetRoute {
  starting('/'),
  signIn('/sign-in'),
  signInCode('/sign-in/code'),
  forgotPassword('/forgot-password'),
  company('/company'),
  overview('/overview'),
  vehicles('/vehicles'),
  vehicle('/vehicles/:vehicleId'),
  drivers('/drivers'),
  earnings('/earnings'),
  alerts('/alerts'),
  account('/account');

  const FleetRoute(this.path);

  final String path;
}

/// The role the backend gives a fleet owner.
const fleetOwnerRole = 'fleet_owner';

/// Where [location] may be shown for [session] (null: it may). Nothing
/// past sign-in shows without a session, and nothing past the company
/// page without the fleet owner role; the backend checks both again on
/// every call.
@visibleForTesting
String? fleetRedirect(AsyncValue<SessionState> session, String location) {
  String? only(FleetRoute route) => location == route.path ? null : route.path;

  if (session.isLoading && !session.hasValue) return only(FleetRoute.starting);
  return switch (session.value) {
    SessionAuthenticated(:final roles) when roles.contains(fleetOwnerRole) =>
      switch (location) {
        '/' ||
        '/sign-in' ||
        '/sign-in/code' ||
        '/forgot-password' ||
        '/company' => FleetRoute.overview.path,
        _ => null,
      },
    SessionAuthenticated() => only(FleetRoute.company),
    // Signed out, expired, or a start that failed: only the ways in.
    _ => switch (location) {
      '/sign-in/code' || '/forgot-password' => null,
      _ => only(FleetRoute.signIn),
    },
  };
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final session = ValueNotifier<AsyncValue<SessionState>>(
    ref.read(sessionControllerProvider),
  );
  ref
    ..listen(sessionControllerProvider, (_, next) => session.value = next)
    ..onDispose(session.dispose);

  GoRoute route(FleetRoute route, Widget Function(GoRouterState) page) =>
      GoRoute(
        path: route.path,
        name: route.name,
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: page(state)),
      );

  final router = GoRouter(
    initialLocation: FleetRoute.starting.path,
    refreshListenable: session,
    redirect: (context, state) =>
        fleetRedirect(session.value, state.matchedLocation),
    routes: [
      route(FleetRoute.starting, (_) => const StartingScreen()),
      route(FleetRoute.signIn, (_) => const SignInScreen()),
      route(FleetRoute.signInCode, (_) => const CodeSignInScreen()),
      route(FleetRoute.forgotPassword, (_) => const ForgotPasswordScreen()),
      route(FleetRoute.company, (_) => const CompanySetupScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            FleetShell(location: state.matchedLocation, child: child),
        routes: [
          route(FleetRoute.overview, (_) => const OverviewScreen()),
          route(FleetRoute.vehicles, (_) => const VehiclesScreen()),
          route(
            FleetRoute.vehicle,
            (state) =>
                VehicleScreen(vehicleId: state.pathParameters['vehicleId']!),
          ),
          route(FleetRoute.drivers, (_) => const DriversScreen()),
          route(FleetRoute.earnings, (_) => const EarningsScreen()),
          route(FleetRoute.alerts, (_) => const AlertsScreen()),
          route(FleetRoute.account, (_) => const AccountScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
