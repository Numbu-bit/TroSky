// The driver's data, for the driver screens (D1, D3, D4, D6). Widgets read
// these providers; only the repositories in trosky_api touch the API.

import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_providers.dart';

/// Who is signed in. Every driver provider watches it, so a different
/// account on the same phone never sees the last one's data.
final driverAccountProvider = Provider.autoDispose<String?>(
  (ref) => switch (ref.watch(sessionControllerProvider).value) {
    SessionAuthenticated(:final user) => user.id,
    _ => null,
  },
);

/// A driver provider for the signed-in account. No automatic retry: each
/// screen shows the failure with its own Retry.
FutureProvider<T> _driverData<T>(Future<T> Function(Ref ref) load) =>
    FutureProvider.autoDispose<T>((ref) {
      ref.watch(driverAccountProvider);
      return load(ref);
    }, retry: noRetry);

/// The signed-in driver's profile: name, approval status, the switch.
final driverProfileProvider = _driverData<Result<DriverResponse>>(
  (ref) => ref.read(driverRepositoryProvider).getMe(),
);

/// Today's assigned trips, soonest first.
final driverTodayTripsProvider =
    _driverData<Result<Paginated<DriverTripSummary>>>(
      (ref) => ref
          .read(driverTripRepositoryProvider)
          .myTrips(day: ref.read(clockProvider)(), limit: 50),
    );

/// Today's earnings total, for the Home stat tile.
final driverEarningsTodayProvider =
    _driverData<Result<EarningsSummaryResponse>>(
      (ref) => ref
          .read(driverTripRepositoryProvider)
          .earnings(period: EarningsPeriod.day),
    );

/// The driver's rating, for the Home stat tile.
final driverRatingProvider = _driverData<Result<DriverRatingSummaryResponse>>(
  (ref) => ref.read(driverRepositoryProvider).ratingSummary(),
);

/// The driver's documents and their review status, for Profile (D5).
final driverDocumentsProvider =
    _driverData<Result<List<VehicleDocumentResponse>>>(
      (ref) => ref.read(driverRepositoryProvider).myDocuments(),
    );

/// The vehicles the driver is assigned to, for Profile (D5).
final driverAssignmentsProvider =
    _driverData<Result<List<DriverAssignmentResponse>>>(
      (ref) => ref.read(driverRepositoryProvider).myAssignments(),
    );

/// This week's earnings by day, for Earnings (D4).
final driverEarningsWeekProvider = _driverData<Result<EarningsSummaryResponse>>(
  (ref) => ref
      .read(driverTripRepositoryProvider)
      .earnings(
        period: EarningsPeriod.day,
        from: weekStart(ref.read(clockProvider)()),
      ),
);

/// What each of today's trips earned, for Earnings (D4).
final driverEarningsTripsProvider =
    _driverData<Result<Paginated<EarningsTripResponse>>>(
      (ref) => ref.read(driverTripRepositoryProvider).earningsTrips(limit: 50),
    );

/// Monday of [day]'s week, at midnight.
DateTime weekStart(DateTime day) {
  final midnight = DateTime(day.year, day.month, day.day);
  return midnight.subtract(Duration(days: midnight.weekday - DateTime.monday));
}

/// The passengers of one trip, in pickup order.
final driverManifestProvider = FutureProvider.autoDispose
    .family<Result<List<ManifestEntryResponse>>, String>((ref, tripId) {
      ref.watch(driverAccountProvider);
      return ref.read(driverTripRepositoryProvider).manifest(tripId);
    }, retry: noRetry);

/// Opens a link in another app (Google Maps, or the browser): true when
/// one opened it. A provider so tests can see the link without a platform.
final openExternalLinkProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  },
);

/// One trip's route with its ordered stops (`GET /trips/{id}`), for
/// "Navigate in Google Maps" (D3).
final driverTripRouteProvider = FutureProvider.autoDispose
    .family<Result<TripDetailResponse>, String>((ref, tripId) {
      ref.watch(driverAccountProvider);
      return ref.read(routeRepositoryProvider).trip(tripId);
    }, retry: noRetry);

const _underWay = {
  TripStatus.boarding,
  TripStatus.inProgress,
  TripStatus.paused,
};

/// The trip the driver is working on: one under way, else the next one
/// they accepted that hasn't left. Null when there is none today.
DriverTripSummary? currentTrip(List<DriverTripSummary> trips) {
  final running = trips.where((t) => _underWay.contains(t.status));
  if (running.isNotEmpty) return running.first;
  final next = trips.where(
    (t) =>
        t.status == TripStatus.scheduled &&
        t.driverResponse == TripAnswer.accepted,
  );
  return next.isEmpty ? null : next.first;
}

/// Whether anyone is still aboard or a trip is under way: the server
/// refuses to take the driver offline then, so the switch says so first.
bool hasWorkInHand(List<DriverTripSummary> trips) => trips.any(
  (t) =>
      _underWay.contains(t.status) ||
      (t.status == TripStatus.scheduled && t.boardedCount > 0),
);

// ─────────────────────────────────────────────────────── Online / Offline

/// The Online/Offline switch, as the server has it. [set] returns the
/// failure when the server refuses (offline with passengers aboard, not
/// yet approved), and leaves the switch as it was.
class DriverAvailabilityController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final profile = await ref.watch(driverProfileProvider.future);
    return profile.valueOrNull?.isOnline ?? false;
  }

  Future<AppFailure?> set({required bool online}) async {
    final before = state.value ?? false;
    final result = await ref
        .read(driverRepositoryProvider)
        .setAvailability(online: online);
    // Signed out or refreshed meanwhile: the answer belongs to no one.
    if (!ref.mounted) return result.failureOrNull;
    switch (result) {
      case Ok(:final value):
        state = AsyncData(value.online);
        return null;
      case Err(:final failure):
        state = AsyncData(before);
        return failure;
    }
  }
}

final driverAvailabilityProvider =
    AsyncNotifierProvider.autoDispose<DriverAvailabilityController, bool>(
      DriverAvailabilityController.new,
      retry: noRetry,
    );

// ─────────────────────────────────────────────────────── Boarding code

/// The QR passengers scan to board [tripId], fetched again when the
/// server says (every 30 s or so) while a screen shows it. A bearer
/// secret: shown, never logged or kept.
class BoardingCodeController extends AsyncNotifier<BoardingCodeResponse> {
  BoardingCodeController(this.tripId);

  final String tripId;
  Timer? _next;

  @override
  Future<BoardingCodeResponse> build() async {
    ref.onDispose(() => _next?.cancel());
    return _fetch();
  }

  Future<BoardingCodeResponse> _fetch() async {
    _next?.cancel();
    final result = await ref
        .read(driverTripRepositoryProvider)
        .boardingCode(tripId);
    // The screen closed meanwhile: no timer for a disposed notifier.
    if (!ref.mounted) {
      return switch (result) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
    }
    switch (result) {
      case Ok(:final value):
        _next = Timer(
          Duration(seconds: value.refreshAfterSeconds.clamp(1, 120)),
          refresh,
        );
        return value;
      case Err(:final failure):
        // Try again shortly: a dropped connection shouldn't leave the
        // passengers with a dead code. Offline or too early won't clear
        // by itself: those wait for the driver's Retry.
        if (!_permanent.contains(failure.code)) {
          _next = Timer(const Duration(seconds: 10), refresh);
        }
        throw failure;
    }
  }

  /// Fetches a fresh code now. Keeps the last one on screen meanwhile.
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_fetch);
    if (ref.mounted) state = next;
  }

  static const _permanent = {
    'DRIVER_OFFLINE',
    'INVALID_STATE_TRANSITION',
    'DRIVER_NOT_APPROVED',
    'FORBIDDEN',
  };
}

final boardingCodeProvider = AsyncNotifierProvider.autoDispose
    .family<BoardingCodeController, BoardingCodeResponse, String>(
      BoardingCodeController.new,
      retry: noRetry,
    );
