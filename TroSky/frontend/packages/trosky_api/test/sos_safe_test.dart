// "I'm safe now": POST /sos/{id}/resolved, backend/app/api/v1/safety.py.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

void main() {
  test('markSosSafe closes the alert by its id', () async {
    final adapter = FakeAdapter(
      (_) async => const FakeReply(200, {
        'id': 'alert-1',
        'trip_id': null,
        'triggered_by': 'user-1',
        'status': 'resolved',
        'resolved_by': 'user-1',
        'resolved_at': '2026-12-22T04:20:00Z',
        'resolution_notes': 'Marked safe by the sender.',
        'created_at': '2026-12-22T04:10:00Z',
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final result = await LiveSafetyRepository(dio).markSosSafe('alert-1');
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/sos/alert-1/resolved');
    expect(
      (result as Ok<SosAlertResponse>).value.status,
      SosAlertStatus.resolved,
    );
  });
}
