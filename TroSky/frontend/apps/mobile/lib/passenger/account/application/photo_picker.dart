import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trosky_api/trosky_api.dart';

/// Why a photo couldn't be picked.
enum PhotoPickFailure {
  /// The camera permission was refused.
  cameraDenied,

  /// Not a JPEG or PNG once picked (e.g. an unconverted HEIC), or unreadable.
  unusable,
}

/// A photo picked, or why not. Both null: the person backed out.
class PhotoPick {
  const PhotoPick({this.photo, this.failure});
  final UploadPhoto? photo;
  final PhotoPickFailure? failure;
}

/// Takes or picks a photo. A seam so widget tests don't need the plugin.
abstract interface class PhotoPicker {
  /// [camera] opens the camera, else the gallery. [front] asks for the
  /// front camera (a selfie). [stem] names the upload (`card-front`).
  Future<PhotoPick> pick({
    required bool camera,
    required String stem,
    bool front = false,
  });
}

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PhotoPick> pick({
    required bool camera,
    required String stem,
    bool front = false,
  }) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
        // Readable for a person checking it, small on a slow network,
        // and re-encoded, which also turns HEIC into JPEG.
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        // Android copies EXIF, position included, onto the scaled photo
        // all the same: [withoutPhotoMetadata] takes it out.
        requestFullMetadata: false,
      );
    } on PlatformException catch (error) {
      return PhotoPick(
        failure: error.code == 'camera_access_denied'
            ? PhotoPickFailure.cameraDenied
            : PhotoPickFailure.unusable,
      );
    }
    if (file == null) return const PhotoPick();
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on Object {
      return const PhotoPick(failure: PhotoPickFailure.unusable);
    } finally {
      // image_picker leaves its resized copy in the app's cache; an ID
      // photo shouldn't outlive the upload on the phone.
      if (!kIsWeb) {
        await deletePickerCopies(File(file.path));
      }
    }
    final photo = uploadPhotoFrom(bytes, stem);
    return photo == null
        ? const PhotoPick(failure: PhotoPickFailure.unusable)
        : PhotoPick(photo: photo);
  }
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
);

/// Deletes [picked] and what image_picker left around it. For a gallery
/// photo on Android it copies the original, full size and with its
/// metadata, to `<cache>/<uuid>/`, and gives back only the scaled copy. A
/// camera photo starts as `<cache>/<uuid>….jpg`, which stays when Android
/// closes the app behind the camera.
Future<void> deletePickerCopies(File picked) async {
  try {
    final parent = picked.parent;
    if (await picked.exists()) await picked.delete();
    if (defaultTargetPlatform != TargetPlatform.android) return;
    // Not scaled: the photo itself was in a copy's folder.
    final inCopy = _uuid.hasMatch(
      parent.uri.pathSegments.reversed.elementAt(1),
    );
    final cache = inCopy ? parent.parent : parent;
    await for (final left in cache.list(followLinks: false)) {
      final name = left.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (!_uuid.hasMatch(name)) continue;
      final copy = left is Directory
          ? name.length == 36
          : left is File && name.endsWith('.jpg');
      if (copy) await left.delete(recursive: true);
    }
  } on Object {
    // Already gone, or the OS will clear it.
  }
}

/// [bytes] without the metadata a camera adds (position, time, phone, its
/// owner, thumbnails), or null when the file can't be read through. The
/// picture data is untouched. A JPEG keeps its orientation, or portrait
/// photos would lie on their side, and its colour profile.
Uint8List? withoutPhotoMetadata(List<int> bytes) {
  final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  try {
    return data[0] == 0xFF ? _cleanJpeg(data) : _cleanPng(data);
  } on RangeError {
    return null; // Cut short or damaged.
  }
}

Uint8List? _cleanJpeg(Uint8List data) {
  final view = ByteData.sublistView(data);
  final out = BytesBuilder()..add(const [0xFF, 0xD8]);
  var orientation = 1;
  final body = BytesBuilder();
  var at = 2;
  while (true) {
    if (data[at] != 0xFF) return null;
    final marker = data[at + 1];
    if (marker == 0xFF) {
      at++; // Padding between segments.
      continue;
    }
    if (marker == 0xD9) {
      // What follows the end (extra pictures, a short video) is dropped.
      body.add(const [0xFF, 0xD9]);
      break;
    }
    final end = at + 2 + view.getUint16(at + 2);
    final segment = Uint8List.sublistView(data, at, end);
    final content = Uint8List.sublistView(segment, 4);
    final isApp = marker >= 0xE0 && marker <= 0xEF;
    final keep = switch (marker) {
      0xE0 => _hasPrefix(content, 'JFIF'),
      0xE2 => _hasPrefix(content, 'ICC_PROFILE'),
      0xEE => _hasPrefix(content, 'Adobe'),
      0xFE => false,
      _ => !isApp,
    };
    if (keep) body.add(segment);
    if (marker == 0xE1 && _hasPrefix(content, 'Exif')) {
      orientation = _orientation(Uint8List.sublistView(content, 6));
    }
    at = end;
    if (marker == 0xDA) {
      // The picture itself, up to the next real marker.
      final start = at;
      while (data[at] != 0xFF ||
          data[at + 1] == 0 ||
          (data[at + 1] >= 0xD0 && data[at + 1] <= 0xD7)) {
        at++;
      }
      body.add(Uint8List.sublistView(data, start, at));
    }
  }
  if (orientation != 1) {
    // An EXIF block with the orientation and nothing else.
    out.add([
      0xFF, 0xE1, 0, 34, // Length: these two bytes, "Exif" and 26 of TIFF.
      0x45, 0x78, 0x69, 0x66, 0, 0,
      0x4D, 0x4D, 0, 42, 0, 0, 0, 8,
      0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0,
      0, 0, 0, 0,
    ]);
  }
  out.add(body.takeBytes());
  return out.takeBytes();
}

bool _hasPrefix(Uint8List content, String prefix) =>
    content.length >= prefix.length &&
    String.fromCharCodes(content, 0, prefix.length) == prefix;

/// The EXIF orientation (1 to 8) in a TIFF block, 1 when there is none.
int _orientation(Uint8List tiff) {
  try {
    final view = ByteData.sublistView(tiff);
    final endian = tiff[0] == 0x49 ? Endian.little : Endian.big;
    final directory = view.getUint32(4, endian);
    final count = view.getUint16(directory, endian);
    for (var i = 0; i < count; i++) {
      final entry = directory + 2 + i * 12;
      if (view.getUint16(entry, endian) != 0x0112) continue;
      final value = view.getUint16(entry + 8, endian);
      return value >= 1 && value <= 8 ? value : 1;
    }
  } on RangeError {
    // Damaged EXIF: shown as it lies.
  }
  return 1;
}

/// Extra chunks that change how the picture looks; the others are dropped.
const _pngKept = {'tRNS', 'gAMA', 'cHRM', 'sRGB', 'iCCP', 'sBIT', 'pHYs'};

Uint8List _cleanPng(Uint8List data) {
  final view = ByteData.sublistView(data);
  final out = BytesBuilder()..add(Uint8List.sublistView(data, 0, 8));
  var at = 8;
  while (true) {
    final end = at + 12 + view.getUint32(at);
    final type = String.fromCharCodes(data, at + 4, at + 8);
    final chunk = Uint8List.sublistView(data, at, end);
    // Chunks a picture needs start with a capital.
    final needed = data[at + 4] & 0x20 == 0;
    if (needed || _pngKept.contains(type)) out.add(chunk);
    if (type == 'IEND') return out.takeBytes();
    at = end;
  }
}

/// [bytes] as an upload named after its real type, or null when it is
/// neither a JPEG nor a PNG (the server checks the same signatures) or is
/// damaged. Metadata is taken out.
UploadPhoto? uploadPhotoFrom(List<int> bytes, String stem) {
  bool startsWith(List<int> signature) =>
      bytes.length > signature.length &&
      [
        for (var i = 0; i < signature.length; i++) bytes[i] == signature[i],
      ].every((same) => same);
  final jpeg = startsWith(const [0xFF, 0xD8, 0xFF]);
  if (!jpeg &&
      !startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return null;
  }
  final clean = withoutPhotoMetadata(bytes);
  if (clean == null) return null;
  return UploadPhoto(
    bytes: clean,
    filename: jpeg ? '$stem.jpg' : '$stem.png',
    contentType: jpeg ? 'image/jpeg' : 'image/png',
  );
}
