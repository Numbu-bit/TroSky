// Photos lose what the camera wrote into them (position, phone, owner)
// before they are uploaded: Android's picker copies it onto the scaled one.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';

List<int> _segment(int marker, List<int> content) => [
  0xFF,
  marker,
  (content.length + 2) >> 8,
  (content.length + 2) & 0xFF,
  ...content,
];

/// An EXIF block, little endian, with [orientation] and the word GPS where
/// a camera would keep the position.
List<int> _exif(int orientation) => [
  ...'Exif'.codeUnits, 0, 0,
  ...'II'.codeUnits, 42, 0, 8, 0, 0, 0,
  1, 0, //
  0x12, 0x01, 3, 0, 1, 0, 0, 0, orientation, 0, 0, 0,
  0, 0, 0, 0,
  ...'GPS-5.6037,-0.1870'.codeUnits,
];

List<int> _photo({int orientation = 1}) => [
  0xFF, 0xD8,
  ..._segment(0xE0, [...'JFIF'.codeUnits, 0]),
  ..._segment(0xE1, _exif(orientation)),
  ..._segment(0xE1, 'http://ns.adobe.com/xap/1.0/ GPS'.codeUnits),
  ..._segment(0xE2, 'ICC_PROFILE'.codeUnits),
  ..._segment(0xE2, 'MPF GPS'.codeUnits),
  ..._segment(0xED, 'Photoshop GPS'.codeUnits),
  ..._segment(0xFE, 'comment GPS'.codeUnits),
  ..._segment(0xDB, [1, 2, 3]),
  ..._segment(0xDA, [9]),
  7, 0xFF, 0, 8, 0xFF, 0xD0, 9, // Picture data, with a stuffed byte.
  ..._segment(0xDA, [10]),
  11,
  0xFF, 0xD9,
  ...'a second picture GPS'.codeUnits,
];

String _text(List<int> bytes) => String.fromCharCodes(bytes);

void main() {
  test('a JPEG loses its position and keeps its picture and colours', () {
    final clean = withoutPhotoMetadata(_photo())!;
    expect(_text(clean), isNot(contains('GPS')));
    expect(_text(clean), isNot(contains('Exif')));
    expect(clean, [
      0xFF,
      0xD8,
      ..._segment(0xE0, [...'JFIF'.codeUnits, 0]),
      ..._segment(0xE2, 'ICC_PROFILE'.codeUnits),
      ..._segment(0xDB, [1, 2, 3]),
      ..._segment(0xDA, [9]),
      7,
      0xFF,
      0,
      8,
      0xFF,
      0xD0,
      9,
      ..._segment(0xDA, [10]),
      11,
      0xFF,
      0xD9,
    ]);
  });

  test('a photo taken on its side keeps its orientation, nothing else', () {
    final clean = withoutPhotoMetadata(_photo(orientation: 6))!;
    expect(_text(clean), isNot(contains('GPS')));
    expect(_text(clean), contains('Exif'));
    // Cleaning again reads the orientation back from the new block.
    expect(withoutPhotoMetadata(clean), clean);
  });

  test('a PNG loses its text and EXIF', () {
    List<int> chunk(String type, List<int> data) => [
      0, 0, 0, data.length, ...type.codeUnits, ...data, 0, 0, 0, 0, //
    ];
    const start = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    final kept = [
      ...start,
      ...chunk('IHDR', [1]),
      ...chunk('gAMA', [2]),
      ...chunk('IDAT', [3]),
      ...chunk('IEND', []),
    ];
    expect(
      withoutPhotoMetadata([
        ...start,
        ...chunk('IHDR', [1]),
        ...chunk('gAMA', [2]),
        ...chunk('eXIf', 'GPS'.codeUnits),
        ...chunk('tEXt', 'GPS'.codeUnits),
        ...chunk('IDAT', [3]),
        ...chunk('IEND', []),
        ...'GPS'.codeUnits,
      ]),
      kept,
    );
  });

  test('a file cut short is refused, not sent as it is', () {
    final photo = _photo();
    expect(uploadPhotoFrom(photo.sublist(0, 60), 'x'), isNull);
  });

  test("image_picker's copies go, other cached files stay", () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final cache = await Directory.systemTemp.createTemp('trosky_picker_');
    addTearDown(() => cache.delete(recursive: true));
    const id = '123e4567-e89b-42d3-a456-426614174000';
    Future<File> put(String path) async {
      final file = File('${cache.path}/$path');
      await file.create(recursive: true);
      return file.writeAsBytes(Uint8List(1));
    }

    final scaled = await put('scaled_street.jpg');
    final original = await put('$id/street.jpg');
    final camera = await put('${id}8123.jpg');
    final tiles = await put('map_tiles/$id');
    final other = await put('statement.csv');
    await deletePickerCopies(scaled);
    expect(scaled.existsSync(), isFalse);
    expect(original.parent.existsSync(), isFalse);
    expect(camera.existsSync(), isFalse);
    expect(tiles.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);

    // Not scaled: the photo itself was in the copy's folder.
    final whole = await put('$id/street.jpg');
    await deletePickerCopies(whole);
    expect(whole.parent.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
  });
}
