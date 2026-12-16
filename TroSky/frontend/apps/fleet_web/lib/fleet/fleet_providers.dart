import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../app/providers.dart';

part 'fleet_providers.g.dart';

/// The signed-in owner's company (`GET /fleet-owners/me`).
@Riverpod(retry: noRetry)
Future<FleetOwnerResponse> fleetOwner(Ref ref) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).getOwner());

/// The owner's fleets, oldest first (`GET /fleets`).
@Riverpod(retry: noRetry)
Future<List<FleetResponse>> fleets(Ref ref) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).listFleets());

/// The fleet the owner picked in the sidebar; null until they pick one.
@Riverpod(keepAlive: true)
class SelectedFleetId extends _$SelectedFleetId {
  @override
  String? build() {
    // A different account starts with no choice of its own.
    ref.watch(sessionControllerProvider);
    return null;
  }

  void select(String fleetId) => state = fleetId;
}

/// The fleet every page shows: the picked one, else the first. Null when
/// the owner has no fleet yet.
@Riverpod(retry: noRetry)
Future<FleetResponse?> currentFleet(Ref ref) async {
  final fleets = await ref.watch(fleetsProvider.future);
  final picked = ref.watch(selectedFleetIdProvider);
  return fleets.where((f) => f.id == picked).firstOrNull ?? fleets.firstOrNull;
}

/// `GET /fleets/{id}/analytics`.
@Riverpod(retry: noRetry)
Future<FleetSummaryResponse> fleetSummary(Ref ref, String fleetId) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).fleetAnalytics(fleetId));

/// `GET /fleets/{id}/live-trips`.
@Riverpod(retry: noRetry)
Future<List<LiveTripResponse>> liveTrips(Ref ref, String fleetId) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).liveTrips(fleetId));

/// `GET /fleets/{id}/vehicles`.
@Riverpod(retry: noRetry)
Future<List<VehicleResponse>> fleetVehicles(Ref ref, String fleetId) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).listVehicles(fleetId));

/// `GET /vehicles/{id}`.
@Riverpod(retry: noRetry)
Future<VehicleResponse> vehicle(Ref ref, String vehicleId) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).getVehicle(vehicleId));

/// `GET /vehicles/{id}/documents`.
@Riverpod(retry: noRetry)
Future<List<VehicleDocumentResponse>> vehicleDocuments(
  Ref ref,
  String vehicleId,
) async => unwrap(
  await ref.watch(fleetRepositoryProvider).listVehicleDocuments(vehicleId),
);

/// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.
@Riverpod(retry: noRetry)
Future<SeatLayoutResponse?> seatLayout(Ref ref, String vehicleId) async {
  final result = await ref
      .watch(fleetRepositoryProvider)
      .getSeatLayout(vehicleId);
  if (result.failureOrNull is NotFoundFailure) return null;
  return unwrap(result);
}

/// `GET /fleets/{id}/drivers`.
@Riverpod(retry: noRetry)
Future<List<FleetDriverResponse>> fleetDrivers(Ref ref, String fleetId) async =>
    unwrap(await ref.watch(fleetRepositoryProvider).fleetDrivers(fleetId));
