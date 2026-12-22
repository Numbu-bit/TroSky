// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The encrypted on-disk cache. One instance per app lifetime.

@ProviderFor(ticketCache)
final ticketCacheProvider = TicketCacheProvider._();

/// The encrypted on-disk cache. One instance per app lifetime.

final class TicketCacheProvider
    extends $FunctionalProvider<TicketCache, TicketCache, TicketCache>
    with $Provider<TicketCache> {
  /// The encrypted on-disk cache. One instance per app lifetime.
  TicketCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ticketCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ticketCacheHash();

  @$internal
  @override
  $ProviderElement<TicketCache> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TicketCache create(Ref ref) {
    return ticketCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TicketCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TicketCache>(value),
    );
  }
}

String _$ticketCacheHash() => r'9186dec6986d66f13a5355691ac49677bf339d92';

/// Cache-first. Emits:
///   1. the cached tickets at once;
///   2. the server's answer when it comes, which replaces the cache;
///   3. if the server can't be reached, the cached tickets again with
///      [BookingTicketsView.staleBannerVisible] on (and
///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
///   4. with nothing cached, the failure: TicketScreen shows its offline
///      state.

@ProviderFor(bookingTickets)
final bookingTicketsProvider = BookingTicketsFamily._();

/// Cache-first. Emits:
///   1. the cached tickets at once;
///   2. the server's answer when it comes, which replaces the cache;
///   3. if the server can't be reached, the cached tickets again with
///      [BookingTicketsView.staleBannerVisible] on (and
///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
///   4. with nothing cached, the failure: TicketScreen shows its offline
///      state.

final class BookingTicketsProvider
    extends
        $FunctionalProvider<
          AsyncValue<BookingTicketsView>,
          BookingTicketsView,
          Stream<BookingTicketsView>
        >
    with
        $FutureModifier<BookingTicketsView>,
        $StreamProvider<BookingTicketsView> {
  /// Cache-first. Emits:
  ///   1. the cached tickets at once;
  ///   2. the server's answer when it comes, which replaces the cache;
  ///   3. if the server can't be reached, the cached tickets again with
  ///      [BookingTicketsView.staleBannerVisible] on (and
  ///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
  ///   4. with nothing cached, the failure: TicketScreen shows its offline
  ///      state.
  BookingTicketsProvider._({
    required BookingTicketsFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'bookingTicketsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookingTicketsHash();

  @override
  String toString() {
    return r'bookingTicketsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<BookingTicketsView> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<BookingTicketsView> create(Ref ref) {
    final argument = this.argument as String;
    return bookingTickets(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookingTicketsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookingTicketsHash() => r'12607779c8d35fb0553f658d9f282b23a29036c4';

/// Cache-first. Emits:
///   1. the cached tickets at once;
///   2. the server's answer when it comes, which replaces the cache;
///   3. if the server can't be reached, the cached tickets again with
///      [BookingTicketsView.staleBannerVisible] on (and
///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
///   4. with nothing cached, the failure: TicketScreen shows its offline
///      state.

final class BookingTicketsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<BookingTicketsView>, String> {
  BookingTicketsFamily._()
    : super(
        retry: noRetry,
        name: r'bookingTicketsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Cache-first. Emits:
  ///   1. the cached tickets at once;
  ///   2. the server's answer when it comes, which replaces the cache;
  ///   3. if the server can't be reached, the cached tickets again with
  ///      [BookingTicketsView.staleBannerVisible] on (and
  ///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
  ///   4. with nothing cached, the failure: TicketScreen shows its offline
  ///      state.

  BookingTicketsProvider call(String bookingId) =>
      BookingTicketsProvider._(argument: bookingId, from: this);

  @override
  String toString() => r'bookingTicketsProvider';
}

/// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
/// again every [ticketRetryEvery] after a failure) and saved with the
/// tickets, so they also show offline.

@ProviderFor(ticketSeatNumbers)
final ticketSeatNumbersProvider = TicketSeatNumbersFamily._();

/// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
/// again every [ticketRetryEvery] after a failure) and saved with the
/// tickets, so they also show offline.

final class TicketSeatNumbersProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, String>>,
          Map<String, String>,
          FutureOr<Map<String, String>>
        >
    with
        $FutureModifier<Map<String, String>>,
        $FutureProvider<Map<String, String>> {
  /// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
  /// again every [ticketRetryEvery] after a failure) and saved with the
  /// tickets, so they also show offline.
  TicketSeatNumbersProvider._({
    required TicketSeatNumbersFamily super.from,
    required BookingResponse super.argument,
  }) : super(
         retry: null,
         name: r'ticketSeatNumbersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$ticketSeatNumbersHash();

  @override
  String toString() {
    return r'ticketSeatNumbersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<String, String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, String>> create(Ref ref) {
    final argument = this.argument as BookingResponse;
    return ticketSeatNumbers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TicketSeatNumbersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$ticketSeatNumbersHash() => r'e1a6dfecd745904b9aa9038b2b2ae67c03308a0a';

/// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
/// again every [ticketRetryEvery] after a failure) and saved with the
/// tickets, so they also show offline.

final class TicketSeatNumbersFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<Map<String, String>>,
          BookingResponse
        > {
  TicketSeatNumbersFamily._()
    : super(
        retry: null,
        name: r'ticketSeatNumbersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
  /// again every [ticketRetryEvery] after a failure) and saved with the
  /// tickets, so they also show offline.

  TicketSeatNumbersProvider call(BookingResponse booking) =>
      TicketSeatNumbersProvider._(argument: booking, from: this);

  @override
  String toString() => r'ticketSeatNumbersProvider';
}
