// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fleet_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signed-in owner's company (`GET /fleet-owners/me`).

@ProviderFor(fleetOwner)
final fleetOwnerProvider = FleetOwnerProvider._();

/// The signed-in owner's company (`GET /fleet-owners/me`).

final class FleetOwnerProvider
    extends
        $FunctionalProvider<
          AsyncValue<FleetOwnerResponse>,
          FleetOwnerResponse,
          FutureOr<FleetOwnerResponse>
        >
    with
        $FutureModifier<FleetOwnerResponse>,
        $FutureProvider<FleetOwnerResponse> {
  /// The signed-in owner's company (`GET /fleet-owners/me`).
  FleetOwnerProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'fleetOwnerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fleetOwnerHash();

  @$internal
  @override
  $FutureProviderElement<FleetOwnerResponse> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FleetOwnerResponse> create(Ref ref) {
    return fleetOwner(ref);
  }
}

String _$fleetOwnerHash() => r'74190848cb205e85e319028a19c9e6b6040e9254';

/// The owner's fleets, oldest first (`GET /fleets`).

@ProviderFor(fleets)
final fleetsProvider = FleetsProvider._();

/// The owner's fleets, oldest first (`GET /fleets`).

final class FleetsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FleetResponse>>,
          List<FleetResponse>,
          FutureOr<List<FleetResponse>>
        >
    with
        $FutureModifier<List<FleetResponse>>,
        $FutureProvider<List<FleetResponse>> {
  /// The owner's fleets, oldest first (`GET /fleets`).
  FleetsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'fleetsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fleetsHash();

  @$internal
  @override
  $FutureProviderElement<List<FleetResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FleetResponse>> create(Ref ref) {
    return fleets(ref);
  }
}

String _$fleetsHash() => r'56ab6377576580731d0515787704e71a9698721c';

/// The fleet the owner picked in the sidebar; null until they pick one.

@ProviderFor(SelectedFleetId)
final selectedFleetIdProvider = SelectedFleetIdProvider._();

/// The fleet the owner picked in the sidebar; null until they pick one.
final class SelectedFleetIdProvider
    extends $NotifierProvider<SelectedFleetId, String?> {
  /// The fleet the owner picked in the sidebar; null until they pick one.
  SelectedFleetIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedFleetIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedFleetIdHash();

  @$internal
  @override
  SelectedFleetId create() => SelectedFleetId();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$selectedFleetIdHash() => r'9347551995274d6f30f0c1a319e1a3aa4ffe574e';

/// The fleet the owner picked in the sidebar; null until they pick one.

abstract class _$SelectedFleetId extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The fleet every page shows: the picked one, else the first. Null when
/// the owner has no fleet yet.

@ProviderFor(currentFleet)
final currentFleetProvider = CurrentFleetProvider._();

/// The fleet every page shows: the picked one, else the first. Null when
/// the owner has no fleet yet.

final class CurrentFleetProvider
    extends
        $FunctionalProvider<
          AsyncValue<FleetResponse?>,
          FleetResponse?,
          FutureOr<FleetResponse?>
        >
    with $FutureModifier<FleetResponse?>, $FutureProvider<FleetResponse?> {
  /// The fleet every page shows: the picked one, else the first. Null when
  /// the owner has no fleet yet.
  CurrentFleetProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'currentFleetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentFleetHash();

  @$internal
  @override
  $FutureProviderElement<FleetResponse?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FleetResponse?> create(Ref ref) {
    return currentFleet(ref);
  }
}

String _$currentFleetHash() => r'2d4ac3edcc3638aba85a68fbfa3ade196af75971';

/// `GET /fleets/{id}/analytics`.

@ProviderFor(fleetSummary)
final fleetSummaryProvider = FleetSummaryFamily._();

/// `GET /fleets/{id}/analytics`.

final class FleetSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<FleetSummaryResponse>,
          FleetSummaryResponse,
          FutureOr<FleetSummaryResponse>
        >
    with
        $FutureModifier<FleetSummaryResponse>,
        $FutureProvider<FleetSummaryResponse> {
  /// `GET /fleets/{id}/analytics`.
  FleetSummaryProvider._({
    required FleetSummaryFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'fleetSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fleetSummaryHash();

  @override
  String toString() {
    return r'fleetSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FleetSummaryResponse> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FleetSummaryResponse> create(Ref ref) {
    final argument = this.argument as String;
    return fleetSummary(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FleetSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fleetSummaryHash() => r'f637b637f483b73afc49f8f8c16a9ab7246a46ae';

/// `GET /fleets/{id}/analytics`.

final class FleetSummaryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FleetSummaryResponse>, String> {
  FleetSummaryFamily._()
    : super(
        retry: noRetry,
        name: r'fleetSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /fleets/{id}/analytics`.

  FleetSummaryProvider call(String fleetId) =>
      FleetSummaryProvider._(argument: fleetId, from: this);

  @override
  String toString() => r'fleetSummaryProvider';
}

/// `GET /fleets/{id}/live-trips`.

@ProviderFor(liveTrips)
final liveTripsProvider = LiveTripsFamily._();

/// `GET /fleets/{id}/live-trips`.

final class LiveTripsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LiveTripResponse>>,
          List<LiveTripResponse>,
          FutureOr<List<LiveTripResponse>>
        >
    with
        $FutureModifier<List<LiveTripResponse>>,
        $FutureProvider<List<LiveTripResponse>> {
  /// `GET /fleets/{id}/live-trips`.
  LiveTripsProvider._({
    required LiveTripsFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'liveTripsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$liveTripsHash();

  @override
  String toString() {
    return r'liveTripsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<LiveTripResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LiveTripResponse>> create(Ref ref) {
    final argument = this.argument as String;
    return liveTrips(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LiveTripsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$liveTripsHash() => r'3d825acf1c599d642864cf90ece69eda25bf64d3';

/// `GET /fleets/{id}/live-trips`.

final class LiveTripsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<LiveTripResponse>>, String> {
  LiveTripsFamily._()
    : super(
        retry: noRetry,
        name: r'liveTripsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /fleets/{id}/live-trips`.

  LiveTripsProvider call(String fleetId) =>
      LiveTripsProvider._(argument: fleetId, from: this);

  @override
  String toString() => r'liveTripsProvider';
}

/// `GET /fleets/{id}/vehicles`.

@ProviderFor(fleetVehicles)
final fleetVehiclesProvider = FleetVehiclesFamily._();

/// `GET /fleets/{id}/vehicles`.

final class FleetVehiclesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VehicleResponse>>,
          List<VehicleResponse>,
          FutureOr<List<VehicleResponse>>
        >
    with
        $FutureModifier<List<VehicleResponse>>,
        $FutureProvider<List<VehicleResponse>> {
  /// `GET /fleets/{id}/vehicles`.
  FleetVehiclesProvider._({
    required FleetVehiclesFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'fleetVehiclesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fleetVehiclesHash();

  @override
  String toString() {
    return r'fleetVehiclesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VehicleResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VehicleResponse>> create(Ref ref) {
    final argument = this.argument as String;
    return fleetVehicles(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FleetVehiclesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fleetVehiclesHash() => r'6140d98949339c1c4c43adf98d620f5c02925d80';

/// `GET /fleets/{id}/vehicles`.

final class FleetVehiclesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VehicleResponse>>, String> {
  FleetVehiclesFamily._()
    : super(
        retry: noRetry,
        name: r'fleetVehiclesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /fleets/{id}/vehicles`.

  FleetVehiclesProvider call(String fleetId) =>
      FleetVehiclesProvider._(argument: fleetId, from: this);

  @override
  String toString() => r'fleetVehiclesProvider';
}

/// `GET /vehicles/{id}`.

@ProviderFor(vehicle)
final vehicleProvider = VehicleFamily._();

/// `GET /vehicles/{id}`.

final class VehicleProvider
    extends
        $FunctionalProvider<
          AsyncValue<VehicleResponse>,
          VehicleResponse,
          FutureOr<VehicleResponse>
        >
    with $FutureModifier<VehicleResponse>, $FutureProvider<VehicleResponse> {
  /// `GET /vehicles/{id}`.
  VehicleProvider._({
    required VehicleFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'vehicleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vehicleHash();

  @override
  String toString() {
    return r'vehicleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VehicleResponse> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VehicleResponse> create(Ref ref) {
    final argument = this.argument as String;
    return vehicle(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VehicleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vehicleHash() => r'0cc53fd71cbf9b5087ad75ad09602c5aecda38ca';

/// `GET /vehicles/{id}`.

final class VehicleFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VehicleResponse>, String> {
  VehicleFamily._()
    : super(
        retry: noRetry,
        name: r'vehicleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /vehicles/{id}`.

  VehicleProvider call(String vehicleId) =>
      VehicleProvider._(argument: vehicleId, from: this);

  @override
  String toString() => r'vehicleProvider';
}

/// `GET /vehicles/{id}/documents`.

@ProviderFor(vehicleDocuments)
final vehicleDocumentsProvider = VehicleDocumentsFamily._();

/// `GET /vehicles/{id}/documents`.

final class VehicleDocumentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VehicleDocumentResponse>>,
          List<VehicleDocumentResponse>,
          FutureOr<List<VehicleDocumentResponse>>
        >
    with
        $FutureModifier<List<VehicleDocumentResponse>>,
        $FutureProvider<List<VehicleDocumentResponse>> {
  /// `GET /vehicles/{id}/documents`.
  VehicleDocumentsProvider._({
    required VehicleDocumentsFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'vehicleDocumentsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vehicleDocumentsHash();

  @override
  String toString() {
    return r'vehicleDocumentsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VehicleDocumentResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VehicleDocumentResponse>> create(Ref ref) {
    final argument = this.argument as String;
    return vehicleDocuments(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VehicleDocumentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vehicleDocumentsHash() => r'042c6cb613d6e499108576e8b69dfb798af8d4b8';

/// `GET /vehicles/{id}/documents`.

final class VehicleDocumentsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<VehicleDocumentResponse>>,
          String
        > {
  VehicleDocumentsFamily._()
    : super(
        retry: noRetry,
        name: r'vehicleDocumentsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /vehicles/{id}/documents`.

  VehicleDocumentsProvider call(String vehicleId) =>
      VehicleDocumentsProvider._(argument: vehicleId, from: this);

  @override
  String toString() => r'vehicleDocumentsProvider';
}

/// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.

@ProviderFor(seatLayout)
final seatLayoutProvider = SeatLayoutFamily._();

/// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.

final class SeatLayoutProvider
    extends
        $FunctionalProvider<
          AsyncValue<SeatLayoutResponse?>,
          SeatLayoutResponse?,
          FutureOr<SeatLayoutResponse?>
        >
    with
        $FutureModifier<SeatLayoutResponse?>,
        $FutureProvider<SeatLayoutResponse?> {
  /// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.
  SeatLayoutProvider._({
    required SeatLayoutFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'seatLayoutProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$seatLayoutHash();

  @override
  String toString() {
    return r'seatLayoutProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SeatLayoutResponse?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SeatLayoutResponse?> create(Ref ref) {
    final argument = this.argument as String;
    return seatLayout(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SeatLayoutProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$seatLayoutHash() => r'a111cb40a53d315756ac6bdd3dc9b59421ac5f9c';

/// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.

final class SeatLayoutFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SeatLayoutResponse?>, String> {
  SeatLayoutFamily._()
    : super(
        retry: noRetry,
        name: r'seatLayoutProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /vehicles/{id}/seat-layout`; null when none is set up yet.

  SeatLayoutProvider call(String vehicleId) =>
      SeatLayoutProvider._(argument: vehicleId, from: this);

  @override
  String toString() => r'seatLayoutProvider';
}

/// `GET /fleets/{id}/drivers`.

@ProviderFor(fleetDrivers)
final fleetDriversProvider = FleetDriversFamily._();

/// `GET /fleets/{id}/drivers`.

final class FleetDriversProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FleetDriverResponse>>,
          List<FleetDriverResponse>,
          FutureOr<List<FleetDriverResponse>>
        >
    with
        $FutureModifier<List<FleetDriverResponse>>,
        $FutureProvider<List<FleetDriverResponse>> {
  /// `GET /fleets/{id}/drivers`.
  FleetDriversProvider._({
    required FleetDriversFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'fleetDriversProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fleetDriversHash();

  @override
  String toString() {
    return r'fleetDriversProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<FleetDriverResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FleetDriverResponse>> create(Ref ref) {
    final argument = this.argument as String;
    return fleetDrivers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FleetDriversProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fleetDriversHash() => r'cf889c2ad2cb0020ef7fc7fb87ffa0e25928ddea';

/// `GET /fleets/{id}/drivers`.

final class FleetDriversFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<List<FleetDriverResponse>>, String> {
  FleetDriversFamily._()
    : super(
        retry: noRetry,
        name: r'fleetDriversProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /fleets/{id}/drivers`.

  FleetDriversProvider call(String fleetId) =>
      FleetDriversProvider._(argument: fleetId, from: this);

  @override
  String toString() => r'fleetDriversProvider';
}
