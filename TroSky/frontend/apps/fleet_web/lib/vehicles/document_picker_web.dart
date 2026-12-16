import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'document_picker.dart';

/// The browser's own `<input type="file">`, so no plugin runs on the page.
class BrowserDocumentPicker implements DocumentPicker {
  @override
  Future<PickedDocument?> pick() {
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
