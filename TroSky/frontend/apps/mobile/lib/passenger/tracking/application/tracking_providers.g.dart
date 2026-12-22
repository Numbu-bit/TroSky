// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens the realtime channel for one trip. Fresh per trip id; the
/// screen disposes it on unmount.

@ProviderFor(tripTrackingService)
final tripTrackingServiceProvider = TripTrackingServiceFamily._();

/// Opens the realtime channel for one trip. Fresh per trip id; the
/// screen disposes it on unmount.

final class TripTrackingServiceProvider
    extends
        $FunctionalProvider<
          TripTrackingService,
          TripTrackingService,
          TripTrackingService
        >
    with $Provider<TripTrackingService> {
  /// Opens the realtime channel for one trip. Fresh per trip id; the
  /// screen disposes it on unmount.
  TripTrackingServiceProvider._({
    required TripTrackingServiceFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'tripTrackingServiceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tripTrackingServiceHash();

  @override
  String toString() {
    return r'tripTrackingServiceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<TripTrackingService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TripTrackingService create(Ref ref) {
    final argument = this.argument as String;
    return tripTrackingService(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TripTrackingService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TripTrackingService>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TripTrackingServiceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tripTrackingServiceHash() =>
    r'eb2160468e34a757c176272d0938c6b900d21d43';

/// Opens the realtime channel for one trip. Fresh per trip id; the
/// screen disposes it on unmount.

final class TripTrackingServiceFamily extends $Family
    with $FunctionalFamilyOverride<TripTrackingService, String> {
  TripTrackingServiceFamily._()
    : super(
        retry: null,
        name: r'tripTrackingServiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Opens the realtime channel for one trip. Fresh per trip id; the
  /// screen disposes it on unmount.

  TripTrackingServiceProvider call(String tripId) =>
      TripTrackingServiceProvider._(argument: tripId, from: this);

  @override
  String toString() => r'tripTrackingServiceProvider';
}
