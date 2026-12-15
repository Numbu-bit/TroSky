// Reading a scanned boarding code on the passenger's phone. The server
// checks the signature, the time window and the vehicle; this only reads
// which trip a code is for, so the app can say "that's another trip"
// without a request. Never trust it for anything else.

import 'dart:convert';

import 'mock/mock_boarding_code.dart';

final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// The longest code the backend accepts (`BoardWithCodeRequest`).
const int boardingCodeMaxLength = 512;

/// The trip a scanned boarding code names, or null when [code] isn't a
/// TroSky boarding code at all (another QR, a ticket, a web link).
///
/// The backend's code is base64url("B1|trip|driver|window|signature")
/// without padding; the mock's is "mock-board.trip.window".
String? boardingCodeTripId(String code) {
  final text = code.trim();
  if (text.isEmpty || text.length > boardingCodeMaxLength) return null;
  final mock = readMockBoardingCode(text, DateTime.now()).tripId;
  if (mock != null) return _uuid.hasMatch(mock) ? mock : null;
  try {
    final padded = text.padRight((text.length + 3) ~/ 4 * 4, '=');
    final parts = utf8.decode(base64Url.decode(padded)).split('|');
    if (parts.length != 5 || parts[0] != 'B1') return null;
    return _uuid.hasMatch(parts[1]) ? parts[1].toLowerCase() : null;
  } on FormatException {
    return null;
  }
}
