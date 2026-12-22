import 'dart:io';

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
        // Leaves out EXIF, so where the photo was taken isn't uploaded.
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
        try {
          await File(file.path).delete();
        } on Object {
          // Already gone, or the OS will clear it.
        }
      }
    }
    final photo = uploadPhotoFrom(bytes, stem);
    return photo == null
        ? const PhotoPick(failure: PhotoPickFailure.unusable)
        : PhotoPick(photo: photo);
  }
}

/// [bytes] as an upload named after its real type, or null when it is
/// neither a JPEG nor a PNG (the server checks the same signatures).
UploadPhoto? uploadPhotoFrom(List<int> bytes, String stem) {
  bool startsWith(List<int> signature) =>
      bytes.length > signature.length &&
      [
        for (var i = 0; i < signature.length; i++) bytes[i] == signature[i],
      ].every((same) => same);
  if (startsWith(const [0xFF, 0xD8, 0xFF])) {
    return UploadPhoto(
      bytes: bytes,
      filename: '$stem.jpg',
      contentType: 'image/jpeg',
    );
  }
  if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return UploadPhoto(
      bytes: bytes,
      filename: '$stem.png',
      contentType: 'image/png',
    );
  }
  return null;
}
