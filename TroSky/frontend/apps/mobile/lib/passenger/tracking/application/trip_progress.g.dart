// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_progress.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Keeps [TripProgress] fresh for one booking. A request that fails leaves
/// what is known in place: an ETA is a time of day, so it stays usable.

@ProviderFor(TripProgressController)
final tripProgressControllerProvider = TripProgressControllerFamily._();

/// Keeps [TripProgress] fresh for one booking. A request that fails leaves
/// what is known in place: an ETA is a time of day, so it stays usable.
final class TripProgressControllerProvider
    extends $NotifierProvider<TripProgressController, TripProgress> {
  /// Keeps [TripProgress] fresh for one booking. A request that fails leaves
  /// what is known in place: an ETA is a time of day, so it stays usable.
  TripProgressControllerProvider._({
    required TripProgressControllerFamily super.from,
    required TrackTripArgs super.argument,
  }) : super(
         retry: null,
         name: r'tripProgressControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tripProgressControllerHash();

  @override
  String toString() {
    return r'tripProgressControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TripProgressController create() => TripProgressController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TripProgress value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TripProgress>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TripProgressControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tripProgressControllerHash() =>
    r'2b3a5d558a86a1f361dfe8f0c22e80361611f528';

/// Keeps [TripProgress] fresh for one booking. A request that fails leaves
/// what is known in place: an ETA is a time of day, so it stays usable.

final class TripProgressControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          TripProgressController,
          TripProgress,
          TripProgress,
          TripProgress,
          TrackTripArgs
        > {
  TripProgressControllerFamily._()
    : super(
        retry: null,
        name: r'tripProgressControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Keeps [TripProgress] fresh for one booking. A request that fails leaves
  /// what is known in place: an ETA is a time of day, so it stays usable.

  TripProgressControllerProvider call(TrackTripArgs args) =>
      TripProgressControllerProvider._(argument: args, from: this);

  @override
  String toString() => r'tripProgressControllerProvider';
}

/// Keeps [TripProgress] fresh for one booking. A request that fails leaves
/// what is known in place: an ETA is a time of day, so it stays usable.

abstract class _$TripProgressController extends $Notifier<TripProgress> {
  late final _$args = ref.$arg as TrackTripArgs;
  TrackTripArgs get args => _$args;

  TripProgress build(TrackTripArgs args);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TripProgress, TripProgress>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TripProgress, TripProgress>,
              TripProgress,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
