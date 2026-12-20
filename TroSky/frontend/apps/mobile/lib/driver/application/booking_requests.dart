// Booking requests (D-13, Figma D2): bookings waiting for this driver to
// accept or decline them. Unanswered at their deadline, the backend moves
// them to another vehicle (booking_acceptance_service.py), so the list is
// fetched again every few seconds while the driver is online.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import 'driver_providers.dart';

/// A request with its deadline on this phone's clock: the server's
/// `seconds_left` added to when the answer arrived, so a phone clock that
/// is off doesn't shorten or lengthen the countdown.
class PendingRequest {
  const PendingRequest(this.request, this.deadline);

  final BookingRequestResponse request;
  final DateTime deadline;

  /// Whole seconds left at [now], never below zero.
  int secondsLeft(DateTime now) {
    final left = deadline.difference(now).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }
}

/// Kill switch for booking requests on the driver app (D2, the Home
/// banner and the trip offer card): on unless the build sets
/// `BOOKING_REQUESTS_ENABLED=false`.
const bool bookingRequestsEnabled = bool.fromEnvironment(
  'BOOKING_REQUESTS_ENABLED',
  defaultValue: true,
);

/// The open requests, the nearest deadline first. Empty while offline:
/// the backend only asks drivers who are online.
class BookingRequestsController extends AsyncNotifier<List<PendingRequest>> {
  /// How often the list is fetched again while someone watches it.
  static const Duration pollEvery = Duration(seconds: 10);

  /// The longest wait between polls after failures (doubling from
  /// [pollEvery]), or what the server's `Retry-After` asks for.
  static const Duration maxBackoff = Duration(seconds: 80);

  Timer? _poll;
  Duration _wait = pollEvery;

  @override
  Future<List<PendingRequest>> build() async {
    ref.watch(driverAccountProvider);
    ref.onDispose(() => _poll?.cancel());
    final online = ref.watch(driverAvailabilityProvider).value ?? false;
    if (!online || !bookingRequestsEnabled) return const [];
    _wait = pollEvery;
    _schedule();
    return _fetch();
  }

  void _schedule() {
    _poll?.cancel();
    _poll = Timer(_wait, () async {
      await refresh();
      if (ref.mounted) _schedule();
    });
  }

  Future<List<PendingRequest>> _fetch() async {
    final result = await ref
        .read(driverTripRepositoryProvider)
        .bookingRequests(limit: 20);
    final now = ref.read(clockProvider)();
    return switch (result) {
      Ok(:final value) => [
        for (final r in value.items)
          if (r.secondsLeft > 0)
            PendingRequest(r, now.add(Duration(seconds: r.secondsLeft))),
      ]..sort((a, b) => a.deadline.compareTo(b.deadline)),
      Err(:final failure) => throw failure,
    };
  }

  /// Fetches the list now. A failed poll keeps the last list on screen:
  /// a dropped connection shouldn't make a request vanish.
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_fetch);
    if (!ref.mounted) return;
    if (next.error case final AppFailure failure) {
      // Back off: a struggling server, or a rate limit, isn't helped by
      // every online driver asking again in 10 s.
      final asked = failure is RateLimitedFailure ? failure.retryAfter : null;
      final doubled = _wait * 2;
      _wait = asked ?? (doubled > maxBackoff ? maxBackoff : doubled);
    } else if (!next.hasError) {
      _wait = pollEvery;
    }
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  /// Takes [bookingId] off the list once it has been answered.
  void answered(String bookingId) {
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final p in list)
        if (p.request.bookingId != bookingId) p,
    ]);
  }
}

final bookingRequestsProvider =
    AsyncNotifierProvider.autoDispose<
      BookingRequestsController,
      List<PendingRequest>
    >(BookingRequestsController.new, retry: noRetry);

/// Booking ids in [requests] that [seen] doesn't hold yet: requests that
/// just arrived, for the alert (sound, vibration, the request screen).
Set<String> newRequestIds(Set<String> seen, List<PendingRequest> requests) => {
  for (final p in requests)
    if (!seen.contains(p.request.bookingId)) p.request.bookingId,
};

/// Whether the request screen is on screen now, so a new request doesn't
/// open it a second time.
class RequestScreenTracker {
  RequestScreenTracker._();

  static int _open = 0;

  static bool get isOpen => _open > 0;

  static void opened() => _open++;

  static void closed() => _open = _open > 0 ? _open - 1 : 0;
}

/// The first of today's trips the driver hasn't answered yet: a trip
/// operations assigned that still needs "Accept trip" or "Decline".
DriverTripSummary? tripAwaitingAnswer(List<DriverTripSummary> trips) => trips
    .where(
      (t) =>
          t.status == TripStatus.scheduled &&
          t.driverResponse == TripAnswer.pending,
    )
    .firstOrNull;
