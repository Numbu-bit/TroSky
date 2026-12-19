// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'owner_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every fleet of the owner with its totals, for V4 Earnings and V7
/// Account. Fetched together: an owner has a handful of fleets.

@ProviderFor(ownerTotals)
final ownerTotalsProvider = OwnerTotalsProvider._();

/// Every fleet of the owner with its totals, for V4 Earnings and V7
/// Account. Fetched together: an owner has a handful of fleets.

final class OwnerTotalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FleetTotals>>,
          List<FleetTotals>,
          FutureOr<List<FleetTotals>>
        >
    with
        $FutureModifier<List<FleetTotals>>,
        $FutureProvider<List<FleetTotals>> {
  /// Every fleet of the owner with its totals, for V4 Earnings and V7
  /// Account. Fetched together: an owner has a handful of fleets.
  OwnerTotalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'ownerTotalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ownerTotalsHash();

  @$internal
  @override
  $FutureProviderElement<List<FleetTotals>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FleetTotals>> create(Ref ref) {
    return ownerTotals(ref);
  }
}

String _$ownerTotalsHash() => r'1e0633061aa7be1a01732ac1bb51ec331f55bec8';

/// V6: what needs attention across [fleetId]'s vehicles, the most urgent
/// first. One documents call per vehicle, run together.

@ProviderFor(fleetAlerts)
final fleetAlertsProvider = FleetAlertsFamily._();

/// V6: what needs attention across [fleetId]'s vehicles, the most urgent
/// first. One documents call per vehicle, run together.

final class FleetAlertsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FleetAlert>>,
          List<FleetAlert>,
          FutureOr<List<FleetAlert>>
        >
    with $FutureModifier<List<FleetAlert>>, $FutureProvider<List<FleetAlert>> {
  /// V6: what needs attention across [fleetId]'s vehicles, the most urgent
  /// first. One documents call per vehicle, run together.
  FleetAlertsProvider._({
    required FleetAlertsFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'fleetAlertsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fleetAlertsHash();

  @override
  String toString() {
    return r'fleetAlertsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<FleetAlert>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FleetAlert>> create(Ref ref) {
    final argument = this.argument as String;
    return fleetAlerts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FleetAlertsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fleetAlertsHash() => r'5d1d2c55bf7deeaf400e4d83d3b2d9cf32a60faf';

/// V6: what needs attention across [fleetId]'s vehicles, the most urgent
/// first. One documents call per vehicle, run together.

final class FleetAlertsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<FleetAlert>>, String> {
  FleetAlertsFamily._()
    : super(
        retry: noRetry,
        name: r'fleetAlertsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// V6: what needs attention across [fleetId]'s vehicles, the most urgent
  /// first. One documents call per vehicle, run together.

  FleetAlertsProvider call(String fleetId) =>
      FleetAlertsProvider._(argument: fleetId, from: this);

  @override
  String toString() => r'fleetAlertsProvider';
}
