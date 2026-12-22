import 'package:mobile/passenger/trips/data/ticket_cache.dart';
import 'package:trosky_api/trosky_api.dart';

/// The encrypted cache, in memory: its disk work never ends in a widget
/// test.
class MemoryTicketCache implements TicketCache {
  final _saved = <String, List<TicketResponse>>{};

  @override
  Future<List<TicketResponse>?> read(String bookingId, {DateTime? now}) async =>
      _saved[bookingId];

  @override
  Future<void> write(String bookingId, List<TicketResponse> tickets) async =>
      _saved[bookingId] = tickets;

  final _numbers = <String, Map<String, String>>{};

  @override
  Future<Map<String, String>> readSeatNumbers(String bookingId) async =>
      _numbers[bookingId] ?? const {};

  @override
  Future<void> writeSeatNumbers(
    String bookingId,
    Map<String, String> numbers,
  ) async => _numbers[bookingId] = {...?_numbers[bookingId], ...numbers};

  @override
  Future<void> wipeAndRotate() async => _saved.clear();

  @override
  Future<void> close() async {}
}
