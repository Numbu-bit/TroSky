// After the trip: the PDF receipt and writing back to support.

import 'dart:typed_data';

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

void main() {
  test('receipt gives the PDF bytes', () async {
    final pdf = Uint8List.fromList('%PDF-1.7 x'.codeUnits);
    final (dio, adapter) = _server(FakeReply(200, pdf));
    final result = await LiveBookingRepository(dio).receipt('b1');
    expect(adapter.requests.single.path, '/bookings/b1/receipt');
    expect(result.valueOrNull, pdf);
  });

  test('a web page instead of a PDF is an error', () async {
    final page = Uint8List.fromList('<html>Sign in to Wi-Fi'.codeUnits);
    final (dio, _) = _server(FakeReply(200, page));
    final result = await LiveBookingRepository(dio).receipt('b1');
    expect((result as Err).failure.code, 'INVALID_RESPONSE');
  });

  test('replyToComplaint posts the body and reads who wrote it', () async {
    final (dio, adapter) = _server(
      const FakeReply(201, {
        'id': 'm2',
        'body': 'It has a red strap.',
        'from_support': false,
        'created_at': '2026-12-22T04:10:00Z',
      }),
    );
    final result = await LiveSafetyRepository(
      dio,
    ).replyToComplaint('c1', 'It has a red strap.');
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/complaints/c1/messages');
    expect(adapter.requests.single.data, {'body': 'It has a red strap.'});
    expect(result.valueOrNull?.fromSupport, isFalse);
  });

  test('a message from an older backend reads as support\'s', () {
    final message = ComplaintMessageResponse.fromJson(const {
      'id': 'm1',
      'body': 'We are looking.',
      'created_at': '2026-12-22T04:10:00Z',
    });
    expect(message.fromSupport, isTrue);
  });

  test('lost_item goes out by its own name', () {
    final json = const FileComplaintRequest(
      category: ComplaintCategory.lostItem,
      subject: 's',
      description: 'd',
    ).toJson();
    expect(json['category'], 'lost_item');
  });
}
