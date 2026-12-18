import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/trips/presentation/ticket_screen.dart';

// Save and Share on the ticket (P-10). These tests run on the Dart VM, which,
// like Android and iOS, drops the name given to XFile.fromData: the share
// sheet's file name has to come from fileNameOverrides.
void main() {
  final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);

  test('names the shared file after the ticket reference', () {
    final params = ticketShareParams(png, 'TRS-7KQ2');

    expect(params.fileNameOverrides, ['ticket-TRS-7KQ2.png']);
  });

  test('never gives share_plus an empty file name', () {
    final params = ticketShareParams(png, 'TRS-7KQ2');

    expect(params.fileNameOverrides, everyElement(isNotEmpty));
    expect(params.fileNameOverrides, hasLength(params.files!.length));
  });

  test('shares the picture itself, as a PNG', () async {
    final params = ticketShareParams(png, 'TRS-7KQ2');
    final file = params.files!.single;

    expect(file.mimeType, 'image/png');
    expect(await file.readAsBytes(), png);
  });
}
