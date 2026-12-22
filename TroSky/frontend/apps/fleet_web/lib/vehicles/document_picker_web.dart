import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import 'document_picker.dart';

/// The browser's own `<input type="file">`, so no plugin runs on the page.
class BrowserDocumentPicker implements DocumentPicker {
  @override
  Future<PickedDocument?> pick({void Function()? onPreparing}) {
    final done = Completer<PickedDocument?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = PickedDocument.accept;
    void finish(PickedDocument? picked) {
      if (!done.isCompleted) done.complete(picked);
    }

    input
      ..onchange = (web.Event _) {
        final file = input.files?.item(0);
        if (file == null) return finish(null);
        final photo = file.type == 'image/jpeg' || file.type == 'image/png';
        if (photo && file.size > PickedDocument.maxBytes) {
          onPreparing?.call();
          unawaited(shrinkPhoto(file).then(finish));
          return;
        }
        finish(
          PickedDocument(
            filename: file.name,
            contentType: file.type,
            size: file.size,
            read: () async =>
                (await file.arrayBuffer().toDart).toDart.asUint8List(),
          ),
        );
      }.toJS
      ..oncancel = (web.Event _) {
        finish(null);
      }.toJS
      ..click();
    return done.future;
  }
}

/// The longest side a photo of a paper keeps when it is made smaller:
/// enough to read the small print.
const int _longestSide = 3000;

/// A photo over the upload limit, drawn again as a smaller JPEG in the
/// browser. When that fails or is still too big, the photo as it was, which
/// the form then refuses by its size.
Future<PickedDocument> shrinkPhoto(web.File file) async {
  final original = PickedDocument(
    filename: file.name,
    contentType: file.type,
    size: file.size,
    read: () async => (await file.arrayBuffer().toDart).toDart.asUint8List(),
  );
  try {
    final bitmap = await web.window.createImageBitmap(file).toDart;
    final longest = math.max(bitmap.width, bitmap.height);
    final scale = math.min(1.0, _longestSide / longest);
    final width = (bitmap.width * scale).round();
    final height = (bitmap.height * scale).round();
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    (canvas.getContext('2d')! as web.CanvasRenderingContext2D)
      // A transparent PNG would turn black.
      ..fillStyle = 'white'.toJS
      ..fillRect(0, 0, width, height)
      ..drawImage(bitmap, 0, 0, width, height);
    bitmap.close();
    for (final quality in const [0.85, 0.7]) {
      final done = Completer<web.Blob?>();
      canvas.toBlob(
        ((web.Blob? blob) => done.complete(blob)).toJS,
        'image/jpeg',
        quality.toJS,
      );
      final blob = await done.future;
      if (blob == null || blob.size > PickedDocument.maxBytes) continue;
      final dot = file.name.lastIndexOf('.');
      return PickedDocument(
        filename: '${dot > 0 ? file.name.substring(0, dot) : file.name}.jpg',
        contentType: 'image/jpeg',
        size: blob.size,
        read: () async =>
            (await blob.arrayBuffer().toDart).toDart.asUint8List(),
      );
    }
  } on Object {
    // Not a photo the browser can draw.
  }
  return original;
}
