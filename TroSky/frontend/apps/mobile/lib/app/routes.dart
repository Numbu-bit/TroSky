import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';

import '../debug/design_gallery.dart';
import '../driver/application/driver_documents.dart';
import '../driver/presentation/active_trip_screen.dart';
import '../driver/presentation/awaiting_approval_screen.dart';
import '../driver/presentation/boarding_qr_screen.dart';
import '../driver/presentation/driver_documents_screen.dart';
import '../driver/presentation/driver_home_screen.dart';
import '../driver/presentation/driver_onboarding_screen.dart';
import '../driver/presentation/driver_profile_screen.dart';
import '../driver/presentation/driver_trips_screen.dart';
import '../driver/presentation/earnings_screen.dart';
import '../driver/shell/driver_shell.dart';
import '../entry/auth/domain/auth_inputs.dart';
import '../entry/auth/presentation/details_screen.dart';
import '../entry/auth/presentation/sign_in_screen.dart';
import '../entry/auth/presentation/verify_code_screen.dart';
import '../entry/auth/presentation/welcome_screen.dart';
import '../entry/onboarding/presentation/onboarding_screen.dart';
import '../entry/splash/presentation/splash_screen.dart';
import '../l10n/app_localizations.dart';
import '../passenger/boarding/application/boarding_providers.dart';
import '../passenger/boarding/presentation/board_scan_screen.dart';
import '../passenger/booking/presentation/payment_screen.dart';
import '../passenger/home/presentation/home_screen.dart';
import '../passenger/search/domain/journey.dart';
import '../passenger/search/presentation/search_results_screen.dart';
import '../passenger/search/presentation/search_screen.dart';
import '../passenger/search/search_prefill.dart';
import '../passenger/seats/domain/seat_selection_args.dart';
import '../passenger/seats/presentation/seat_selection_screen.dart';
import '../passenger/shell/passenger_shell.dart';
import '../passenger/tracking/domain/track_trip_args.dart';
import '../passenger/tracking/presentation/track_trip_screen.dart';
import '../passenger/trips/domain/ticket_args.dart';
import '../passenger/trips/domain/trip_details_args.dart';
import '../passenger/trips/presentation/booking_details_screen.dart';
import '../passenger/trips/presentation/ticket_screen.dart';
import '../passenger/trips/presentation/trip_details_screen.dart';
import '../passenger/trips/presentation/trips_screen.dart';
import '../passenger/account/domain/account_args.dart';
import '../passenger/account/presentation/devices_screen.dart';
import '../passenger/account/presentation/about_screen.dart';
import '../passenger/account/presentation/change_email_screen.dart';
import '../passenger/account/presentation/change_password_screen.dart';
import '../passenger/account/presentation/change_phone_screen.dart';
import '../passenger/account/presentation/delete_account_screen.dart';
import '../passenger/account/presentation/ghana_card_screen.dart';
import '../passenger/account/presentation/language_screen.dart';
import '../passenger/account/presentation/personal_info_screen.dart';
import '../passenger/account/presentation/profile_screen.dart';
import '../passenger/account/presentation/reset_password_screen.dart';
import '../passenger/account/presentation/trusted_contacts_screen.dart';
import '../passenger/demand/presentation/route_request_screen.dart';
import '../passenger/favourites/presentation/favourites_screen.dart';
import '../passenger/subscribe/presentation/subscribe_screen.dart';
import '../passenger/notifications/presentation/notifications_screen.dart';
import '../passenger/safety/domain/safety_args.dart';
import '../passenger/safety/domain/trip_help.dart';
import '../passenger/safety/presentation/my_reports_screen.dart';
import '../passenger/safety/presentation/rate_screen.dart';
import '../passenger/safety/presentation/report_screen.dart';
import '../passenger/safety/presentation/sos_screen.dart';
import '../passenger/safety/presentation/trip_help_screen.dart';
import '../passenger/wallet/domain/wallet_args.dart';
import '../passenger/wallet/presentation/top_up_screen.dart';
import '../passenger/wallet/presentation/wallet_screen.dart';
import '../driver/presentation/incident_report_screen.dart';
import '../driver/presentation/ride_request_screen.dart';
import '../driver/presentation/trip_receipts_screen.dart';
import '../driver/presentation/withdraw_screen.dart';
import 'feature_flag_providers.dart';
import 'placeholder_screen.dart';

part 'routes.g.dart';

/// Every route of the mobile app. Navigate with `context.goNamed(route.name)`.
enum AppRoute {
  splash('/'),
  onboarding('/onboarding'),

  /// S-04, the start of sign-up.
  welcome('/welcome'),

  /// S-06; `extra` is the E.164 phone from Welcome.
  details('/welcome/details'),

  /// S-07; `extra` is a [CodeRequest].
  verifyCode('/verify-code'),

  /// S-05; `extra` may be a [SignInArgs].
  signIn('/sign-in'),

  /// The passenger tabs (decision 12): Home (P-01), Trips (P-15), then
  /// placeholders.
  home('/home'),
  trips('/trips'),
  wallet('/wallet'),
  profile('/profile'),

  /// Opened over the tabs, from Home. Placeholders until built.
  /// Search (P-02); `extra` may be a [SearchPrefill].
  search('/search'),

  /// Search Results (P-03); `extra` is a [JourneySearch].
  searchResults('/search/results'),

  /// Ask for a route TroSky doesn't run (derived); `extra` may be a
  /// [RouteRequestArgs].
  routeRequest('/route-request'),

  /// Seat Selection (P-05); `extra` is a [SeatSelectionArgs].
  seatSelection('/seats'),

  /// Payment (P-07, placeholder): a held booking; `extra` is a
  /// [PaymentArgs].
  payment('/payment'),

  /// Booking details (P-16), from Trips; `extra` may be the
  /// [BookingResponse] as listed.
  bookingDetails('/bookings/:bookingId'),

  /// Ticket / Boarding Pass (P-10): one QR per seat, swipeable;
  /// `extra` is a [TicketArgs]. Gated by `TICKET_QR_ENABLED`.
  ticket('/bookings/:bookingId/ticket'),

  /// Board by scanning the driver's QR (decision 34). `extra` is the
  /// [BookingResponse]. Gated by `BOARD_BY_SCAN_ENABLED`.
  boardScan('/bookings/:bookingId/board'),

  /// Trip details (P-04, derived): the whole trip around a booking
  /// (route, stops, vehicle, driver, seats). `extra` is a
  /// [TripDetailsArgs]. Gated by `TRIP_DETAILS_ENABLED`.
  tripDetails('/bookings/:bookingId/trip-details'),

  /// Live tracking (P-11): full-screen map + bottom card. `extra` is a
  /// [TrackTripArgs]. Gated by `TRIP_TRACKING_ENABLED`.
  trackTrip('/bookings/:bookingId/track'),

  /// Top up (P-18, derived): one screen to add GHS to the in-app wallet
  /// via MoMo. `extra` is a [TopUpArgs]. Gated by `WALLET_ENABLED`.
  topUp('/wallet/top-up'),

  /// SOS (P-12): full-screen Emergency. `extra` may be a [SosArgs] (trip
  /// context). Gated by `SOS_ENABLED`.
  sosAlert('/sos/alert'),

  /// Report (P-13): report an issue on a completed trip. `extra` is a
  /// [ReportArgs]. Gated by `REPORT_ENABLED`.
  report('/bookings/:bookingId/report'),

  /// Get help with a trip (derived from P-13): a complaint on the booking.
  /// `extra` is a [TripHelpArgs]. Gated by `REPORT_ENABLED`.
  tripHelp('/bookings/:bookingId/help'),

  /// My reports (derived) and one report with support's answers. Gated by
  /// `REPORT_ENABLED`.
  myReports('/reports'),
  reportDetails('/reports/:reportId'),

  /// Rate (P-14): rate a completed trip. `extra` is a [RateArgs]. Gated
  /// by `RATE_ENABLED`.
  rate('/bookings/:bookingId/rate'),

  /// Personal information (P-22) — sub-page of Profile. Gated by
  /// `ACCOUNT_ENABLED`.
  personalInfo('/profile/personal-info'),

  /// Change password (P-23) — signed-in rotate. Gated by
  /// `ACCOUNT_ENABLED`.
  changePassword('/profile/change-password'),

  /// Change email, step a (P-24a) — new email + current password.
  /// Gated by `ACCOUNT_ENABLED`.
  changeEmail('/profile/change-email'),

  /// Change email, step b (P-24b) — OTP verify. `extra` is a
  /// [ChangeEmailVerifyArgs]. Gated by `ACCOUNT_ENABLED`.
  changeEmailVerify('/profile/change-email/verify'),

  /// Change phone number (derived from P-24): the new number and the
  /// current password, then the code; the second's `extra` is a
  /// [ChangePhoneVerifyArgs]. Gated by `ACCOUNT_ENABLED`.
  changePhone('/profile/change-phone'),
  changePhoneVerify('/profile/change-phone/verify'),

  /// Delete account (P-25) — type-to-confirm + password. Gated by
  /// `ACCOUNT_ENABLED`.
  deleteAccount('/profile/delete'),

  /// Devices & sessions (P-21d): signed-in phones, sign out others.
  /// Gated by `ACCOUNT_ENABLED`.
  devices('/profile/devices'),

  /// Ghana Card verification (P-21b, derived): optional. Gated by
  /// `ACCOUNT_ENABLED` and `GHANA_CARD_ENABLED`.
  ghanaCard('/profile/ghana-card'),

  /// Trusted contacts (P-21c, derived): who an SOS is texted to. Gated
  /// by `ACCOUNT_ENABLED`.
  trustedContacts('/profile/trusted-contacts'),

  /// Reset password step A (S-09a): enter the identifier the code goes
  /// to. Public; no `ACCOUNT_ENABLED` gate.
  resetPassword('/reset-password'),

  /// Reset password step B (S-09b): enter code + new password. `extra`
  /// is a [ResetPasswordArgs].
  resetPasswordNew('/reset-password/new'),
  notifications('/notifications'),
  favouriteRoutes('/favourite-routes'),

  /// Language (P-28) — sub-page of Profile. Static, en_GH only.
  language('/profile/language'),

  /// About TroSky (P-29) — sub-page of Profile. Version, Terms,
  /// Privacy, Open-source licenses.
  about('/profile/about'),

  /// Report a problem (P-13, general) — from Profile, no trip
  /// context. Same ReportScreen as the trip-scoped flow; ReportArgs
  /// with tripId=null routes through a local-only outbox submit.
  reportGeneral('/report'),
  subscribe('/subscribe'),
  sos('/sos'),

  /// D-01, driver registration.
  driverOnboarding('/driver/onboarding'),

  /// D-03, waiting for an admin to approve the driver.
  driverAwaitingApproval('/driver/awaiting-approval'),

  /// The driver's tabs (D1, trips, D4, profile).
  driverHome('/driver/home'),
  driverTrips('/driver/trips'),
  driverEarnings('/driver/earnings'),
  driverProfile('/driver/profile'),

  /// D3, one trip: manifest, start, drop off, complete.
  driverTrip('/driver/trip/:tripId'),

  /// D6, the rotating boarding QR passengers scan.
  driverBoardingQr('/driver/trip/:tripId/boarding-qr'),

  /// D7, what one trip's passengers paid.
  driverReceipts('/driver/trip/:tripId/receipts'),

  /// D8, report an incident on a trip. Gated by `REPORT_ENABLED`.
  driverIncident('/driver/trip/:tripId/incident'),

  /// D2 (D-13), booking requests to accept or decline.
  driverRequests('/driver/requests'),

  /// D-02, the papers an admin checks (decision 45), and one paper's
  /// upload page (`:kind` is a [DriverDocumentKind] slug).
  driverDocuments('/driver/documents'),
  driverDocumentUpload('/driver/documents/:kind'),

  /// D9, pay earnings out to mobile money. Gated by `WALLET_ENABLED`.
  driverWithdraw('/driver/withdraw'),

  /// Debug builds only: every trosky_ui token and component. Open it with
  /// `flutter run --route /_gallery`.
  gallery('/_gallery');

  const AppRoute(this.path);

  final String path;
}

/// A UUID, as the backend's ids are.
final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final accountOn = ref.read(accountEnabledProvider);
  final notificationsOn = ref.read(notificationsEnabledProvider);
  final reportOn = ref.read(reportEnabledProvider);
  final sosOn = ref.read(sosEnabledProvider);
  GoRoute route(AppRoute route, GoRouterWidgetBuilder builder) =>
      GoRoute(path: route.path, name: route.name, builder: builder);

  final router = GoRouter(
    // In a browser a reload, or a #/ address opened in a new tab, would
    // otherwise build that screen straight away, before the splash restores
    // the session: its first calls go out without a token (WEB.md). The
    // web always starts at the splash, like the phone.
    initialLocation: AppRoute.splash.path,
    overridePlatformDefaultLocation: kIsWeb,
    routes: [
      route(AppRoute.splash, (context, state) => const SplashScreen()),
      route(AppRoute.onboarding, (context, state) => const OnboardingScreen()),
      route(AppRoute.welcome, (context, state) => const WelcomeScreen()),
      GoRoute(
        path: AppRoute.details.path,
        name: AppRoute.details.name,
        // The phone only travels in memory; without it, start again.
        redirect: (context, state) =>
            state.extra is String ? null : AppRoute.welcome.path,
        builder: (context, state) =>
            DetailsScreen(phone: state.extra! as String),
      ),
      GoRoute(
        path: AppRoute.verifyCode.path,
        name: AppRoute.verifyCode.name,
        redirect: (context, state) =>
            state.extra is CodeRequest ? null : AppRoute.signIn.path,
        builder: (context, state) =>
            VerifyCodeScreen(request: state.extra! as CodeRequest),
      ),
      route(
        AppRoute.signIn,
        (context, state) => SignInScreen(
          args: state.extra is SignInArgs
              ? state.extra! as SignInArgs
              : const SignInArgs(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => PassengerShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              route(AppRoute.home, (context, state) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              route(AppRoute.trips, (context, state) => const TripsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              route(
                AppRoute.wallet,
                (context, state) => walletEnabled
                    ? const WalletScreen()
                    : PlaceholderScreen(routeName: AppRoute.wallet.name),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              route(
                AppRoute.profile,
                (context, state) => accountOn
                    ? const ProfileScreen()
                    : SignedInPlaceholder(routeName: AppRoute.profile.name),
              ),
            ],
          ),
        ],
      ),
      route(
        AppRoute.search,
        (context, state) => SearchScreen(
          prefill: state.extra is SearchPrefill
              ? state.extra! as SearchPrefill
              : null,
        ),
      ),
      GoRoute(
        path: AppRoute.searchResults.path,
        name: AppRoute.searchResults.name,
        // The search only travels in memory; without it, start again.
        redirect: (context, state) =>
            state.extra is JourneySearch ? null : AppRoute.search.path,
        builder: (context, state) =>
            SearchResultsScreen(search: state.extra! as JourneySearch),
      ),
      route(
        AppRoute.routeRequest,
        (context, state) => RouteRequestScreen(
          args: state.extra is RouteRequestArgs
              ? state.extra! as RouteRequestArgs
              : const RouteRequestArgs(),
        ),
      ),
      GoRoute(
        path: AppRoute.seatSelection.path,
        name: AppRoute.seatSelection.name,
        redirect: (context, state) =>
            state.extra is SeatSelectionArgs ? null : AppRoute.home.path,
        builder: (context, state) =>
            SeatSelectionScreen(args: state.extra! as SeatSelectionArgs),
      ),
      GoRoute(
        path: AppRoute.payment.path,
        name: AppRoute.payment.name,
        // The booking only travels in memory; Home's card opens a held one.
        redirect: (context, state) =>
            state.extra is PaymentArgs ? null : AppRoute.home.path,
        builder: (context, state) =>
            PaymentScreen(args: state.extra! as PaymentArgs),
      ),
      GoRoute(
        path: AppRoute.bookingDetails.path,
        name: AppRoute.bookingDetails.name,
        builder: (context, state) => BookingDetailsScreen(
          bookingId: state.pathParameters['bookingId']!,
          initial: state.extra is BookingResponse
              ? state.extra! as BookingResponse
              : null,
        ),
      ),
      GoRoute(
        path: AppRoute.ticket.path,
        name: AppRoute.ticket.name,
        redirect: (context, state) =>
            state.extra is TicketArgs ? null : AppRoute.trips.path,
        builder: (context, state) =>
            TicketScreen(args: state.extra! as TicketArgs),
      ),
      GoRoute(
        path: AppRoute.boardScan.path,
        name: AppRoute.boardScan.name,
        redirect: (context, state) =>
            ref.read(boardByScanEnabledProvider) &&
                state.extra is BookingResponse
            ? null
            : AppRoute.trips.path,
        builder: (context, state) =>
            BoardScanScreen(booking: state.extra! as BookingResponse),
      ),
      GoRoute(
        path: AppRoute.tripDetails.path,
        name: AppRoute.tripDetails.name,
        redirect: (context, state) =>
            state.extra is TripDetailsArgs ? null : AppRoute.trips.path,
        builder: (context, state) =>
            TripDetailsScreen(args: state.extra! as TripDetailsArgs),
      ),
      GoRoute(
        path: AppRoute.trackTrip.path,
        name: AppRoute.trackTrip.name,
        redirect: (context, state) =>
            state.extra is TrackTripArgs ? null : AppRoute.trips.path,
        builder: (context, state) =>
            TrackTripScreen(args: state.extra! as TrackTripArgs),
      ),
      GoRoute(
        path: AppRoute.topUp.path,
        name: AppRoute.topUp.name,
        redirect: (context, state) => state.extra is TopUpArgs
            ? (walletEnabled ? null : AppRoute.wallet.path)
            : AppRoute.wallet.path,
        builder: (context, state) =>
            TopUpScreen(args: state.extra! as TopUpArgs),
      ),
      GoRoute(
        path: AppRoute.sosAlert.path,
        name: AppRoute.sosAlert.name,
        redirect: (context, state) => sosOn ? null : AppRoute.home.path,
        builder: (context, state) => SosScreen(
          args: state.extra is SosArgs
              ? state.extra! as SosArgs
              : const SosArgs(),
        ),
      ),
      GoRoute(
        path: AppRoute.report.path,
        name: AppRoute.report.name,
        redirect: (context, state) => state.extra is ReportArgs
            ? (reportOn ? null : AppRoute.trips.path)
            : AppRoute.trips.path,
        builder: (context, state) =>
            ReportScreen(args: state.extra! as ReportArgs),
      ),
      GoRoute(
        path: AppRoute.tripHelp.path,
        name: AppRoute.tripHelp.name,
        redirect: (context, state) => reportOn && state.extra is TripHelpArgs
            ? null
            : AppRoute.trips.path,
        builder: (context, state) =>
            TripHelpScreen(args: state.extra! as TripHelpArgs),
      ),
      GoRoute(
        path: AppRoute.myReports.path,
        name: AppRoute.myReports.name,
        redirect: (context, state) => reportOn ? null : AppRoute.profile.path,
        builder: (context, state) => const MyReportsScreen(),
      ),
      GoRoute(
        path: AppRoute.reportDetails.path,
        name: AppRoute.reportDetails.name,
        redirect: (context, state) => reportOn ? null : AppRoute.profile.path,
        builder: (context, state) =>
            ReportDetailsScreen(reportId: state.pathParameters['reportId']!),
      ),
      GoRoute(
        path: AppRoute.rate.path,
        name: AppRoute.rate.name,
        redirect: (context, state) => state.extra is RateArgs
            ? (ref.read(rateEnabledProvider) ? null : AppRoute.trips.path)
            : AppRoute.trips.path,
        builder: (context, state) => RateScreen(args: state.extra! as RateArgs),
      ),
      GoRoute(
        path: AppRoute.personalInfo.path,
        name: AppRoute.personalInfo.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const PersonalInfoScreen(),
      ),
      GoRoute(
        path: AppRoute.devices.path,
        name: AppRoute.devices.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const DevicesScreen(),
      ),
      GoRoute(
        path: AppRoute.changePassword.path,
        name: AppRoute.changePassword.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: AppRoute.changeEmail.path,
        name: AppRoute.changeEmail.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const ChangeEmailRequestScreen(),
      ),
      GoRoute(
        path: AppRoute.changeEmailVerify.path,
        name: AppRoute.changeEmailVerify.name,
        redirect: (context, state) {
          if (!accountOn) return AppRoute.profile.path;
          return state.extra is ChangeEmailVerifyArgs
              ? null
              : AppRoute.changeEmail.path;
        },
        builder: (context, state) => ChangeEmailVerifyScreen(
          args: state.extra! as ChangeEmailVerifyArgs,
        ),
      ),
      GoRoute(
        path: AppRoute.changePhone.path,
        name: AppRoute.changePhone.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const ChangePhoneScreen(),
      ),
      GoRoute(
        path: AppRoute.changePhoneVerify.path,
        name: AppRoute.changePhoneVerify.name,
        redirect: (context, state) {
          if (!accountOn) return AppRoute.profile.path;
          return state.extra is ChangePhoneVerifyArgs
              ? null
              : AppRoute.changePhone.path;
        },
        builder: (context, state) => ChangePhoneVerifyScreen(
          args: state.extra! as ChangePhoneVerifyArgs,
        ),
      ),
      GoRoute(
        path: AppRoute.deleteAccount.path,
        name: AppRoute.deleteAccount.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: AppRoute.ghanaCard.path,
        name: AppRoute.ghanaCard.name,
        redirect: (context, state) =>
            accountOn && ghanaCardEnabled ? null : AppRoute.profile.path,
        builder: (context, state) => const GhanaCardScreen(),
      ),
      GoRoute(
        path: AppRoute.trustedContacts.path,
        name: AppRoute.trustedContacts.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const TrustedContactsScreen(),
      ),
      route(
        AppRoute.resetPassword,
        (context, state) => const RequestResetScreen(),
      ),
      GoRoute(
        path: AppRoute.resetPasswordNew.path,
        name: AppRoute.resetPasswordNew.name,
        redirect: (context, state) => state.extra is ResetPasswordArgs
            ? null
            : AppRoute.resetPassword.path,
        builder: (context, state) =>
            NewPasswordScreen(args: state.extra! as ResetPasswordArgs),
      ),
      route(
        AppRoute.notifications,
        (context, state) => notificationsOn
            ? const NotificationsScreen(from: 'profile')
            : PushedPlaceholder(
                title: AppLocalizations.of(context).placeholderNotifications,
              ),
      ),
      route(
        AppRoute.favouriteRoutes,
        (context, state) => favouritesEnabled
            ? const FavouritesScreen()
            : PushedPlaceholder(
                title: AppLocalizations.of(context).placeholderFavouriteRoutes,
              ),
      ),
      GoRoute(
        path: AppRoute.language.path,
        name: AppRoute.language.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: AppRoute.about.path,
        name: AppRoute.about.name,
        redirect: (context, state) => accountOn ? null : AppRoute.profile.path,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoute.reportGeneral.path,
        name: AppRoute.reportGeneral.name,
        redirect: (context, state) => reportOn ? null : AppRoute.profile.path,
        builder: (context, state) => const ReportScreen(args: ReportArgs()),
      ),
      // Subscribe your commute (P10, decision 38): the Home banner opens it.
      route(AppRoute.subscribe, (context, state) => const SubscribeScreen()),
      // AppRoute.sos is retained as a defensive placeholder: Home SOS now
      // pushes AppRoute.sosAlert. A persistent deep link from an older
      // version still lands here instead of 404.
      for (final (pushed, title)
          in <(AppRoute, String Function(AppLocalizations))>[
            (AppRoute.sos, (l10n) => l10n.placeholderSos),
          ])
        route(
          pushed,
          (context, state) =>
              PushedPlaceholder(title: title(AppLocalizations.of(context))),
        ),
      route(
        AppRoute.driverOnboarding,
        (context, state) => const DriverOnboardingScreen(),
      ),
      route(
        AppRoute.driverAwaitingApproval,
        (context, state) => const AwaitingApprovalScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => DriverShell(shell: shell),
        branches: [
          for (final (tab, screen) in <(AppRoute, Widget)>[
            (AppRoute.driverHome, const DriverHomeScreen()),
            (AppRoute.driverTrips, const DriverTripsScreen()),
            (AppRoute.driverEarnings, const EarningsScreen()),
            (AppRoute.driverProfile, const DriverProfileScreen()),
          ])
            StatefulShellBranch(
              routes: [route(tab, (context, state) => screen)],
            ),
        ],
      ),
      GoRoute(
        path: AppRoute.driverTrip.path,
        name: AppRoute.driverTrip.name,
        // Only a trip id the server sent; anything else goes home.
        redirect: (context, state) =>
            _uuid.hasMatch(state.pathParameters['tripId'] ?? '')
            ? null
            : AppRoute.driverHome.path,
        builder: (context, state) =>
            ActiveTripScreen(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: AppRoute.driverBoardingQr.path,
        name: AppRoute.driverBoardingQr.name,
        // Only a trip id the server sent; anything else goes home.
        redirect: (context, state) =>
            _uuid.hasMatch(state.pathParameters['tripId'] ?? '')
            ? null
            : AppRoute.driverHome.path,
        builder: (context, state) =>
            BoardingQrScreen(tripId: state.pathParameters['tripId']!),
      ),
      for (final (route, screen) in <(AppRoute, Widget Function(String))>[
        (AppRoute.driverReceipts, (id) => TripReceiptsScreen(tripId: id)),
        if (reportOn)
          (AppRoute.driverIncident, (id) => IncidentReportScreen(tripId: id)),
      ])
        GoRoute(
          path: route.path,
          name: route.name,
          // Only a trip id the server sent; anything else goes home.
          redirect: (context, state) =>
              _uuid.hasMatch(state.pathParameters['tripId'] ?? '')
              ? null
              : AppRoute.driverHome.path,
          builder: (context, state) => screen(state.pathParameters['tripId']!),
        ),
      route(
        AppRoute.driverDocuments,
        (context, state) => const DriverDocumentsScreen(),
      ),
      GoRoute(
        path: AppRoute.driverDocumentUpload.path,
        name: AppRoute.driverDocumentUpload.name,
        // Only a paper the app knows; anything else goes to the list.
        redirect: (context, state) =>
            DriverDocumentKind.fromSlug(state.pathParameters['kind']) == null
            ? AppRoute.driverDocuments.path
            : null,
        builder: (context, state) => DriverDocumentUploadScreen(
          kind: DriverDocumentKind.fromSlug(state.pathParameters['kind'])!,
        ),
      ),
      route(
        AppRoute.driverRequests,
        (context, state) => const RideRequestScreen(),
      ),
      if (walletEnabled)
        route(
          AppRoute.driverWithdraw,
          (context, state) => const WithdrawScreen(),
        ),
      if (kDebugMode)
        route(AppRoute.gallery, (context, state) => const DesignGallery()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
