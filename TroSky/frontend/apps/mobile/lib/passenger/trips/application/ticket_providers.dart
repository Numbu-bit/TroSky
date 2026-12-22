import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';
import '../../../app/telemetry.dart';
import '../../seats/application/seat_providers.dart';
import '../data/ticket_cache.dart';

part 'ticket_providers.g.dart';

/// The encrypted on-disk cache. One instance per app lifetime.
@Riverpod(keepAlive: true)
TicketCache ticketCache(Ref ref) => TicketCache();

/// Why a tickets refresh failed. Mapped from the backend failure into
/// one of the five analytics reasons the Step 16 spec locked in.
enum TicketFetchFailure {
  network,
  timeout,
  server5xx,
  server4xx,
  decode;

  String get payload => switch (this) {
    TicketFetchFailure.network => 'network',
    TicketFetchFailure.timeout => 'timeout',
    TicketFetchFailure.server5xx => 'server_5xx',
    TicketFetchFailure.server4xx => 'server_4xx',
    TicketFetchFailure.decode => 'decode',
  };
}

/// The render-visible answer: a list of tickets, and whether the most
/// recent refresh failed while cache was shown (controls the "last
/// synced" banner).
class BookingTicketsView {
  const BookingTicketsView({
    required this.tickets,
    required this.staleBannerVisible,
  });

  final List<TicketResponse> tickets;

  /// True when we're showing cache because the last refresh failed.
  final bool staleBannerVisible;
}

/// A failed refresh or seat map is tried again this often while the
/// ticket is on screen.
const Duration ticketRetryEvery = Duration(seconds: 15);

/// Cache-first. Emits:
///   1. the cached tickets at once;
///   2. the server's answer when it comes, which replaces the cache;
///   3. if the server can't be reached, the cached tickets again with
///      [BookingTicketsView.staleBannerVisible] on (and
///      `ticket_fetch_failed` once), then tries every [ticketRetryEvery];
///   4. with nothing cached, the failure: TicketScreen shows its offline
///      state.
@Riverpod(retry: noRetry)
Stream<BookingTicketsView> bookingTickets(Ref ref, String bookingId) async* {
  final repo = ref.watch(ticketRepositoryProvider);
  final cache = ref.watch(ticketCacheProvider);
  final telemetry = ref.watch(telemetryProvider);
  Timer? timer;
  ref.onDispose(() => timer?.cancel());
  final cached = await _orNull(() => cache.read(bookingId));
  final hasCache = cached != null && cached.isNotEmpty;
  if (hasCache) {
    yield BookingTicketsView(tickets: cached, staleBannerVisible: false);
  }
  var failed = false;
  while (true) {
    switch (await repo.listForBooking(bookingId)) {
      case Ok(:final value):
        if (value.isNotEmpty) {
          await _orNull(() => cache.write(bookingId, value));
        }
        yield BookingTicketsView(tickets: value, staleBannerVisible: false);
        return;
      case Err(:final failure):
        if (!failed) {
          telemetry.emit(
            TelemetryEvent('ticket_fetch_failed', {
              'reason': _failureReason(failure).payload,
            }),
          );
        }
        if (!hasCache) throw failure;
        if (!failed) {
          yield BookingTicketsView(tickets: cached, staleBannerVisible: true);
        }
        failed = true;
    }
    if (!ref.mounted) return;
    final wait = Completer<void>();
    timer = Timer(ticketRetryEvery, wait.complete);
    await wait.future;
    if (!ref.mounted) return;
  }
}

/// The phone's storage is a bonus here: when it fails, the tickets still
/// come from the server.
Future<T?> _orNull<T>(Future<T?> Function() read) async {
  try {
    return await read();
  } on Object {
    return null;
  }
}

/// [booking]'s seat numbers by ticket id, from the trip's seat map (tried
/// again every [ticketRetryEvery] after a failure) and saved with the
/// tickets, so they also show offline.
@riverpod
Future<Map<String, String>> ticketSeatNumbers(
  Ref ref,
  BookingResponse booking,
) async {
  final cache = ref.watch(ticketCacheProvider);
  final tickets =
      ref.watch(bookingTicketsProvider(booking.id)).value?.tickets ?? const [];
  final map = tripSeatsProvider(booking.tripId);
  final seats = ref.watch(map);
  if (seats.hasError && !seats.isLoading) {
    final timer = Timer(ticketRetryEvery, () => ref.invalidate(map));
    ref.onDispose(timer.cancel);
  }
  final saved =
      await _orNull(() => cache.readSeatNumbers(booking.id)) ?? const {};
  final numbers = {
    for (final seat in seats.value?.seats ?? const <TripSeatResponse>[])
      seat.id: seat.seatNumber,
  };
  final seatOf = {for (final p in booking.passengers) p.id: p.seatId};
  final fresh = {
    for (final t in tickets) t.id: ?numbers[seatOf[t.bookingPassengerId]],
  };
  final all = {...saved, ...fresh};
  if (!mapEquals(all, saved)) {
    await _orNull(() => cache.writeSeatNumbers(booking.id, fresh));
  }
  return all;
}

TicketFetchFailure _failureReason(AppFailure failure) {
  if (failure is NetworkFailure) return TicketFetchFailure.network;
  if (failure is TimeoutFailure) return TicketFetchFailure.timeout;
  final status = failure.statusCode;
  if (status != null && status >= 500) return TicketFetchFailure.server5xx;
  if (status != null && status >= 400) return TicketFetchFailure.server4xx;
  return TicketFetchFailure.decode;
}
