import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'document_picker_stub.dart'
    if (dart.library.js_interop) 'document_picker_web.dart'
    as platform;

part 'document_picker.g.dart';

/// A file the owner chose, not read yet: its size and type are checked
/// first.
class PickedDocument {
  const PickedDocument({
    required this.filename,
    required this.contentType,
    required this.size,
    required this.read,
  });

  final String filename;
  final String contentType;
  final int size;
  final Future<Uint8List> Function() read;

  /// The backend's limits: `ALLOWED_UPLOAD_MIME_TYPES`, and 5 MB for a whole
  /// request (`MAX_REQUEST_BODY_BYTES`), which its 10 MB for a file
  /// (`MAX_UPLOAD_SIZE_BYTES`) can't pass. 32 KB of it is left for the
  /// form around the file.
  static const int maxBytes = 5 * 1024 * 1024 - 32 * 1024;
  static const Set<String> types = {
    'application/pdf',
    'image/jpeg',
    'image/png',
  };

  /// What the browser's chooser offers.
  static const String accept = '.pdf,.jpg,.jpeg,.png';

  bool get tooLarge => size <= 0 || size > maxBytes;
  bool get wrongType => !types.contains(contentType);
}

/// Opens the browser's file chooser; null when the owner cancels.
abstract interface class DocumentPicker {
  /// [onPreparing] runs when a file was chosen that takes a moment to get
  /// ready (a big photo).
  Future<PickedDocument?> pick({void Function()? onPreparing});
}

@Riverpod(keepAlive: true)
DocumentPicker documentPicker(Ref ref) => platform.BrowserDocumentPicker();
