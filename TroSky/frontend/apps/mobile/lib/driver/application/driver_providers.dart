// The driver's data, for the driver screens (D1, D3, D4, D6). Widgets read
// these providers; only the repositories in trosky_api touch the API.

import 'dart:async';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import 'driver_documents.dart';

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

/// Whether [failure] says nothing about the request itself: no connection,
/// a timeout, or a server that is busy or down. Trying again can work.
bool isConnectionFailure(AppFailure failure) => switch (failure) {
  NetworkFailure() ||
  TimeoutFailure() ||
  RateLimitedFailure() ||
  ServerFailure() => true,
  _ => false,
};

/// The last good answers a trip needs, in memory, so a refresh in a dead
/// zone doesn't take the trip and its passenger list off the screen (and
/// stop the GPS reports, which follow today's trips). Names are PII: never
/// on disk, and gone with the account.
class DriverSavedCopy {
  final Map<String, ({Object value, DateTime at})> _copies = {};
  final Set<String> _showing = {};

  /// [result], or the copy saved under [key] when the server couldn't be
  /// reached. [usable] refuses a copy that is out of date.
  Result<T> keep<T extends Object>(
    String key,
    Result<T> result,
    DateTime now, {
    bool Function(DateTime savedAt)? usable,
  }) {
    _showing.remove(key);
    switch (result) {
      case Ok(:final value):
        _copies[key] = (value: value, at: now);
        return result;
      case Err(:final failure):
        final copy = _copies[key];
        if (copy == null || !isConnectionFailure(failure)) return result;
        if (usable != null && !usable(copy.at)) return result;
        _showing.add(key);
        return Ok(copy.value as T);
    }
  }

  /// When the copy shown for [key] was fetched; null when what is shown
  /// came straight from the server.
  DateTime? showing(String key) =>
      _showing.contains(key) ? _copies[key]?.at : null;
}

/// One per signed-in account: another account starts with none.
final driverSavedCopyProvider = Provider<DriverSavedCopy>((ref) {
  ref.watch(
    sessionControllerProvider.select(
      (session) => switch (session.value) {
        SessionAuthenticated(:final user) => user.id,
        _ => null,
      },
    ),
  );
  return DriverSavedCopy();
});

const String todayTripsKey = 'today';
String manifestKey(String tripId) => 'manifest:$tripId';

/// Today's assigned trips, soonest first. Offline, the last ones fetched
/// today.
final driverTodayTripsProvider =
    _driverData<Result<Paginated<DriverTripSummary>>>((ref) async {
      final copy = ref.read(driverSavedCopyProvider);
      final now = ref.read(clockProvider)();
      final result = await ref
          .read(driverTripRepositoryProvider)
          .myTrips(day: now, limit: 50);
      return copy.keep(
        todayTripsKey,
        result,
        now,
        usable: (at) => DateUtils.isSameDay(at, now),
      );
    });

/// Today's earnings total, for the Home stat tile.
final driverEarningsTodayProvider =
    _driverData<Result<EarningsSummaryResponse>>(
      (ref) => ref
          .read(driverTripRepositoryProvider)
          .earnings(period: EarningsPeriod.day),
    );

/// Acceptance and cancellation rates over 30 days, for Profile.
final driverPerformanceProvider =
    _driverData<Result<DriverPerformanceResponse>>(
      (ref) => ref.read(driverRepositoryProvider).performance(),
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

/// Whether the driver's insurance is in date.
final driverInsuranceProvider = _driverData<Result<InsuranceStandingResponse>>(
  (ref) => ref.read(driverRepositoryProvider).myInsurance(),
);

/// What Home reminds the driver of about their papers; null while loading,
/// after a failure, or with nothing to do.
final driverPaperNoticeProvider = Provider.autoDispose<DriverPaperNotice?>((
  ref,
) {
  final profile = ref.watch(driverProfileProvider).value?.valueOrNull;
  final documents = ref.watch(driverDocumentsProvider).value?.valueOrNull;
  if (profile == null || documents == null) return null;
  if (profile.status != ApprovalStatus.approved) return null;
  return paperNotice(
    documents: documents,
    licenceExpiry: profile.licenseExpiry,
    insurance: ref.watch(driverInsuranceProvider).value?.valueOrNull,
    now: ref.read(clockProvider)(),
  );
});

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

/// Monday of [day]'s week, at midnight.
DateTime weekStart(DateTime day) {
  final midnight = DateTime(day.year, day.month, day.day);
  return midnight.subtract(Duration(days: midnight.weekday - DateTime.monday));
}

/// The passengers of one trip, in pickup order. Offline, the last list
/// fetched.
final driverManifestProvider = FutureProvider.autoDispose
    .family<Result<List<ManifestEntryResponse>>, String>((ref, tripId) async {
      ref.watch(driverAccountProvider);
      final copy = ref.read(driverSavedCopyProvider);
      final now = ref.read(clockProvider)();
      return copy.keep(
        manifestKey(tripId),
        await ref.read(driverTripRepositoryProvider).manifest(tripId),
        now,
      );
    }, retry: noRetry);

const _underWay = {
  TripStatus.boarding,
  TripStatus.inProgress,
  TripStatus.paused,
};

/// The trip the driver is on the road with now, if any.
DriverTripSummary? tripUnderWay(List<DriverTripSummary> trips) =>
    trips.where((t) => _underWay.contains(t.status)).firstOrNull;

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
