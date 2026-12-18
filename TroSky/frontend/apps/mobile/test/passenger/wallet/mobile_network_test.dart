import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/wallet/domain/mobile_network.dart';

void main() {
  test('prefixes map to their networks', () {
    for (final p in ['24', '25', '53', '54', '55', '59']) {
      expect(networkOf('+233${p}1234567'), MobileNetwork.mtn, reason: p);
    }
    for (final p in ['20', '50']) {
      expect(networkOf('+233${p}1234567'), MobileNetwork.telecel, reason: p);
    }
    for (final p in ['26', '27', '56', '57']) {
      expect(networkOf('+233${p}1234567'), MobileNetwork.airteltigo);
    }
  });

  test('unknown prefixes and malformed numbers have no network', () {
    expect(networkOf('+233301234567'), isNull);
    expect(networkOf('+23324123456'), isNull);
    expect(networkOf('0241234567'), isNull);
  });
}
