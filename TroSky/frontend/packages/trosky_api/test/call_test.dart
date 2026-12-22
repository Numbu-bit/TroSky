import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

/// As the backend sends it (backend/app/schemas/calls.py).
const _join = '''
{"id": "c1", "trip_id": "t1", "booking_id": "b1", "status": "ringing",
 "direction": "outgoing", "other_party": "driver", "other_party_name": "Kofi",
 "created_at": "2026-12-22T08:00:00Z", "expires_at": "2026-12-22T08:00:45Z",
 "answered_at": null, "ended_at": null,
 "join_url": "wss://calls.example", "join_token": "secret"}''';

Map<String, dynamic> _json(String text) =>
    jsonDecode(text) as Map<String, dynamic>;

void main() {
  test('reads a call, and keeps its token out of text', () {
    final join = CallJoinResponse.fromJson(_json(_join));
    expect(join.call.status, CallStatus.ringing);
    expect(join.call.incoming, isFalse);
    expect(join.call.withDriver, isTrue);
    expect(join.call.otherPartyName, 'Kofi');
    expect(join.token, 'secret');
    expect('$join', isNot(contains('secret')));
  });

  test('a status this app does not know is a call that is over', () {
    final call = CallResponse.fromJson({..._json(_join), 'status': 'parked'});
    expect(call.status.live, isFalse);
  });

  test('no call now', () {
    final none = CurrentCallResponse.fromJson(
      _json('{"call": null, "can_be_called": true}'),
    );
    expect(none.call, isNull);
    expect(none.canBeCalled, isTrue);
  });

  test('a passenger list from before calls still opens', () {
    final entry = ManifestEntryResponse.fromJson(
      _json('''
{"ticket_id": "t", "booking_passenger_id": "p", "booking_reference": "r",
 "seat_id": "s", "seat_label": "1", "passenger_full_name": "Ama Mensah",
 "phone_number": "+23324•••4567", "pickup_stop_name": "Madina",
 "dropoff_stop_name": "Circle", "boarded": false}'''),
    );
    expect(entry.canCall, isFalse);
    expect(entry.bookingId, isNull);
    expect('$entry', isNot(contains('4567')));
  });

  test('the mock picks up after a moment', () async {
    var now = DateTime.utc(2026, 12, 22, 8);
    final calls = MockCallRepository(clock: () => now);
    final call = (await calls.start('b1')).valueOrNull!.call;
    expect(call.status, CallStatus.ringing);
    now = now.add(const Duration(seconds: 5));
    final later = (await calls.call(call.id)).valueOrNull!;
    expect(later.status, CallStatus.answered);
    expect(later.answeredAt, now);
    final over = (await calls.end(call.id)).valueOrNull!;
    expect(over.status, CallStatus.ended);
  });
}
