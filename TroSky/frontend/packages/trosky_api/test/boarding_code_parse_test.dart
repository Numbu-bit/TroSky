import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

const _trip = '3f2a9c1e-7b4d-4e8a-9c60-1d2e3f4a5b6c';
const _driver = '5a1e9c37-2d4b-4c8f-9e60-1b7d3f2a8c94';

/// As backend/app/utilities/boarding_code.py writes it: no padding.
String _backend(String raw) =>
    base64Url.encode(utf8.encode(raw)).replaceAll('=', '');

void main() {
  test("reads the trip from the backend's code", () {
    expect(
      boardingCodeTripId(_backend('B1|$_trip|$_driver|59012345|ab12cd')),
      _trip,
    );
  });

  test("reads the mock's code only when asked", () {
    final code = mockBoardingCode(_trip.toUpperCase(), DateTime.now());
    expect(boardingCodeTripId(code, acceptMock: true), _trip);
    expect(boardingCodeTripId(code), isNull);
  });

  test('anything else is not a boarding code', () {
    for (final other in [
      '',
      'https://example.com/pay',
      'TKT-8Q2M',
      _backend('B2|$_trip|$_driver|1|ab'),
      _backend('B1|not-a-trip|$_driver|1|ab'),
      _backend('B1|$_trip|$_driver|1'),
      '%%%not base64%%%',
      'x' * 600,
    ]) {
      expect(boardingCodeTripId(other), isNull, reason: other);
    }
  });
}
