// A driver's pay on hold: only what still is.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

import 'support/fake_adapter.dart';

void main() {
  test('asks for held pay by the name the server knows', () async {
    final adapter = FakeAdapter(
      (_) async => const FakeReply(200, {
        'items': <Object?>[],
        'total': 0,
        'limit': 50,
        'offset': 0,
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final result = await LivePaymentRepository(dio).heldEarnings();
    expect(result.valueOrNull?.items, isEmpty);
    final request = adapter.requests.single;
    expect(request.path, '/wallet/held-earnings');
    // `status` would be ignored, and pay already released shown as held.
    expect(request.queryParameters, {'earning_status': 'held', 'limit': 50});
  });
}
