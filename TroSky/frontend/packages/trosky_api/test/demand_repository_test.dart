// The waiting list, route requests and the change of phone number.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

(Dio, FakeAdapter) _server(FakeReply reply) {
  final adapter = FakeAdapter((_) async => reply);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return (dio, adapter);
}

const _entry = {
  'id': 'w1',
  'status': 'offered',
  'origin_stop_id': 's1',
  'origin_stop_name': 'Madina',
  'destination_stop_id': 's2',
  'destination_stop_name': 'Circle',
  'travel_date': '2026-12-24',
  'wanted_from': '2026-12-24T09:30:00Z',
  'wanted_until': '2026-12-24T23:59:00Z',
  'seats': 2,
  'people_ahead': 0,
  'offered_trip': {
    'trip_id': 't1',
    'route_name': 'Madina - Circle',
    'scheduled_departure_at': '2026-12-24T10:00:00Z',
    'available_seats': 3,
  },
  'offer_expires_at': '2026-12-24T08:05:00Z',
  'created_at': '2026-12-22T08:00:00Z',
};

void main() {
  test('joinWaitingList sends the stretch, day and time', () async {
    final (dio, adapter) = _server(const FakeReply(201, _entry));
    final result = await LiveDemandRepository(dio).joinWaitingList(
      const JoinWaitingListRequest(
        originStopId: 's1',
        destinationStopId: 's2',
        travelDate: '2026-12-24',
        departureAfter: '09:30',
        seats: 2,
      ),
    );
    expect(adapter.requests.single.path, '/waiting-list');
    expect(adapter.requests.single.data, {
      'origin_stop_id': 's1',
      'destination_stop_id': 's2',
      'travel_date': '2026-12-24',
      'departure_after': '09:30',
      'seats': 2,
    });
    final entry = result.valueOrNull!;
    expect(entry.status, WaitingStatus.offered);
    expect(entry.offeredTrip?.availableSeats, 3);
    expect(entry.offerExpiresAt, DateTime.utc(2026, 12, 24, 8, 5));
  });

  test('waitingList reads entries without an offer', () async {
    final (dio, _) = _server(
      FakeReply(200, [
        {
          ..._entry,
          'status': 'waiting',
          'offered_trip': null,
          'offer_expires_at': null,
        },
      ]),
    );
    final entry = (await LiveDemandRepository(
      dio,
    ).waitingList()).valueOrNull!.single;
    expect(entry.status, WaitingStatus.waiting);
    expect(entry.offeredTrip, isNull);
  });

  test('leaveWaitingList deletes the entry', () async {
    final (dio, adapter) = _server(const FakeReply(204));
    final result = await LiveDemandRepository(dio).leaveWaitingList('w1');
    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '/waiting-list/w1');
    expect(result, isA<Ok<void>>());
  });

  test('requestRoute leaves out an empty note', () async {
    final (dio, adapter) = _server(
      const FakeReply(200, {
        'id': 'r1',
        'origin_name': 'Dodowa',
        'destination_name': 'Osu',
        'note': null,
        'status': 'open',
      }),
    );
    final result = await LiveDemandRepository(dio).requestRoute(
      const RouteRequestCreateRequest(
        originName: 'Dodowa',
        destinationName: 'Osu',
      ),
    );
    expect(adapter.requests.single.path, '/route-requests');
    expect(adapter.requests.single.data, {
      'origin_name': 'Dodowa',
      'destination_name': 'Osu',
    });
    expect(result.valueOrNull?.status, RouteRequestStatus.open);
  });

  test('a phone change says how its code was sent', () async {
    final (dio, adapter) = _server(
      const FakeReply(200, {
        'message': 'sent',
        'channel': 'email',
        'otp_sent_to': 'ama@example.com',
        'expires_in_seconds': 600,
      }),
    );
    final result = await LivePhoneChangeRepository(dio).start(
      const ChangePhoneRequest(
        newPhoneNumber: '+233201234567',
        currentPassword: 'secret',
      ),
    );
    expect(adapter.requests.single.path, '/users/me/change-phone');
    expect(result.valueOrNull?.channel, PhoneChangeChannel.email);
  });

  test('the mock waits, leaves and asks in memory', () async {
    final mock = MockDemandRepository();
    final entry = (await mock.joinWaitingList(
      JoinWaitingListRequest(
        originStopId: MockBackend.stops['Madina']!.id,
        destinationStopId: MockBackend.stops['Circle']!.id,
        travelDate: '2026-12-24',
      ),
    )).valueOrNull!;
    expect(entry.originStopName, 'Madina');
    expect((await mock.waitingList()).valueOrNull, hasLength(1));
    await mock.leaveWaitingList(entry.id);
    expect((await mock.waitingList()).valueOrNull, isEmpty);
  });
}
