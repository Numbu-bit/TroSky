// Deep-link routing for P-20 Inbox notifications (step 21/close-stubs-C).
//
// Backend-shaped `deep_link` field maps to a GoRouter route + optional
// extra. Supported shapes come from the staging probe: /bookings/{id},
// /trips/{id}/track, /wallet, /wallet/transactions/{id}, /profile,
// /search?origin_stop_id=...&destination_stop_id=..., /sos/{alert_id}.
// Anything we can't map falls back to the Notifications inbox and
// emits `notification_unroutable {type, path_pattern}` so we can see
// unknown shapes in telemetry.

import 'package:trosky_api/trosky_api.dart';

import '../../../app/routes.dart';
import '../../account/domain/account_args.dart';
import '../../safety/domain/safety_args.dart';
import '../../search/search_prefill.dart';

/// The route name + optional `extra` a notification's deep link
/// resolves to, plus the pattern-with-slot-placeholders the link
/// matched for `notification_unroutable` telemetry.
class NotificationRoute {
  const NotificationRoute({
    required this.routeName,
    required this.pathPattern,
    this.extra,
    this.pathParameters = const {},
    this.useGo = false,
  });

  final String routeName;

  /// Stable slot-replaced pattern (e.g. `/bookings/{id}`) — used in
  /// `notification_unroutable` so analytics never see a raw id.
  final String pathPattern;

  final Object? extra;
  final Map<String, String> pathParameters;

  /// When true the shell switches tab via `go` instead of pushing a
  /// new route over the notifications screen — used for the four tab
  /// destinations (home / trips / wallet / profile).
  final bool useGo;
}

/// `NotificationRouter.resolve` returns a `NotificationRoute` for a
/// deep link we understand, or null for one we don't. Null callers
/// should fall back to the inbox and emit `notification_unroutable`
/// with `pathPattern` hints.
abstract final class NotificationRouter {
  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static NotificationRoute? resolve(
    NotificationResponse notification, {
    required bool trackingEnabled,
    bool driver = false,
  }) {
    // A booking request opens the requests list straight away; its link
    // (/driver/trips/{id}) alone can't tell it from a trip assignment.
    if (driver && notification.data['action'] == 'booking_request') {
      return NotificationRoute(
        routeName: AppRoute.driverRequests.name,
        pathPattern: '/driver/trips/{id}',
      );
    }
    // TroSky support answered a report. It has no link of its own.
    if (!driver && notification.data['type'] == 'complaint_message') {
      final id = notification.data['complaint_id'];
      if (id is String && _uuid.hasMatch(id)) {
        return NotificationRoute(
          routeName: AppRoute.reportDetails.name,
          pathPattern: '/reports/{id}',
          pathParameters: {'reportId': id},
        );
      }
    }
    return resolveLink(
      notification.deepLink,
      category: notification.category,
      trackingEnabled: trackingEnabled,
      driver: driver,
    );
  }

  /// [resolve] for a bare link, e.g. the `deep_link` in a push
  /// notification's data. [category] is null when it isn't known, which
  /// never opens the SOS flow. [driver] is true in the driver app: it
  /// only opens the driver's own screens, never a passenger tab.
  static NotificationRoute? resolveLink(
    String? deepLink, {
    required NotificationCategory? category,
    required bool trackingEnabled,
    bool driver = false,
  }) {
    final link = deepLink?.trim();
    if (link == null || link.isEmpty) return null;
    final uri = Uri.tryParse(link);
    if (uri == null || uri.pathSegments.isEmpty) return null;
    final segments = uri.pathSegments;
    if (driver) return _driverRoute(segments);

    // /bookings/{id} and /bookings/{id}/rate (treated as bookingDetails).
    if (segments[0] == 'bookings' && segments.length >= 2) {
      return NotificationRoute(
        routeName: AppRoute.bookingDetails.name,
        pathPattern: '/bookings/{id}',
        pathParameters: {'bookingId': segments[1]},
      );
    }

    // /trips/{id}/track — only when TRIP_TRACKING_ENABLED and the
    // target booking is known to the caller. We send the caller to
    // the booking details page; it already has the live Track button
    // and knows the booking.
    if (segments[0] == 'trips' &&
        segments.length >= 3 &&
        segments[2] == 'track') {
      if (!trackingEnabled) return null;
      return NotificationRoute(
        routeName: AppRoute.trips.name,
        pathPattern: '/trips/{id}/track',
        useGo: true,
      );
    }

    // /wallet and /wallet/transactions/{id}.
    if (segments[0] == 'wallet') {
      return NotificationRoute(
        routeName: AppRoute.wallet.name,
        pathPattern: segments.length >= 3 && segments[1] == 'transactions'
            ? '/wallet/transactions/{id}'
            : '/wallet',
        useGo: true,
      );
    }

    // /profile.
    if (segments[0] == 'profile' && segments.length == 1) {
      return NotificationRoute(
        routeName: AppRoute.profile.name,
        pathPattern: '/profile',
        useGo: true,
      );
    }

    // /profile/ghana-card: "Your Ghana Card is verified" or "We couldn't
    // verify your Ghana Card".
    if (segments[0] == 'profile' &&
        segments.length == 2 &&
        segments[1] == 'ghana-card' &&
        ghanaCardEnabled) {
      return NotificationRoute(
        routeName: AppRoute.ghanaCard.name,
        pathPattern: '/profile/ghana-card',
      );
    }

    // /search?origin_stop_id=…&origin_stop_name=… and the same for the
    // destination: with both stops named (a seat came free, a booking
    // nobody could take) it searches them at once, on `travel_date` when
    // the link carries one. Anything less opens Search blank.
    if (segments[0] == 'search' && segments.length == 1) {
      return NotificationRoute(
        routeName: AppRoute.search.name,
        pathPattern: '/search',
        extra: _searchPrefill(uri.queryParameters),
      );
    }

    // /sos/{alert_id} — only when the notification was in the safety
    // category, so a crafted link can't push a passenger into the SOS
    // flow from a transactional item.
    if (segments[0] == 'sos' &&
        segments.length >= 2 &&
        category == NotificationCategory.safety) {
      return NotificationRoute(
        routeName: AppRoute.sosAlert.name,
        pathPattern: '/sos/{alert_id}',
        extra: const SosArgs(),
      );
    }

    return null;
  }

  static SearchPrefill? _searchPrefill(Map<String, String> query) {
    final from = query['origin_stop_id'] ?? '';
    final to = query['destination_stop_id'] ?? '';
    final fromName = query['origin_stop_name'] ?? '';
    final toName = query['destination_stop_name'] ?? '';
    if (!_uuid.hasMatch(from) || !_uuid.hasMatch(to)) return null;
    if (fromName.isEmpty || toName.isEmpty) return null;
    return SearchPrefill(
      originStopId: from,
      originStopName: fromName,
      destinationStopId: to,
      destinationStopName: toName,
      travelDate: DateTime.tryParse(query['travel_date'] ?? ''),
    );
  }

  /// The driver's links (backend notification_links.py): a trip (a
  /// request, an assignment or a cancellation) opens Home, which lists
  /// them; documents and insurance reminders open Documents; /profile
  /// opens the driver Profile. Anything else stays in the inbox.
  static NotificationRoute? _driverRoute(List<String> segments) {
    if (segments.length == 3 &&
        segments[0] == 'driver' &&
        segments[1] == 'trips') {
      return NotificationRoute(
        routeName: AppRoute.driverHome.name,
        pathPattern: '/driver/trips/{id}',
        useGo: true,
      );
    }
    if (segments.length == 2 &&
        segments[0] == 'driver' &&
        (segments[1] == 'documents' || segments[1] == 'insurance')) {
      return NotificationRoute(
        routeName: AppRoute.driverDocuments.name,
        pathPattern: '/driver/${segments[1]}',
      );
    }
    if (segments.length == 1 && segments[0] == 'profile') {
      return NotificationRoute(
        routeName: AppRoute.driverProfile.name,
        pathPattern: '/profile',
        useGo: true,
      );
    }
    return null;
  }

  /// Slot-replaced pattern of [link] for telemetry when we can't
  /// route — never the raw ids or query values.
  static String patternOf(String? link) {
    if (link == null || link.isEmpty) return 'empty';
    final uri = Uri.tryParse(link);
    if (uri == null || uri.pathSegments.isEmpty) return 'invalid';
    final slots = <String>[];
    for (var i = 0; i < uri.pathSegments.length; i++) {
      final segment = uri.pathSegments[i];
      // A path segment that looks like a uuid, hex, or digit-only id
      // is replaced with {id}; a literal segment is kept so the
      // pattern reads as a shape.
      slots.add(
        RegExp(r'^[0-9a-f-]{6,}$').hasMatch(segment) ||
                RegExp(r'^\d+$').hasMatch(segment)
            ? '{id}'
            : segment,
      );
    }
    return '/${slots.join('/')}';
  }
}
