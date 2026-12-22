import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// A link with `download`, pressed once: the file is made in the page and
/// never leaves the browser.
bool saveCsv(String filename, String csv) {
  try {
    final url = web.URL.createObjectURL(
      web.Blob(
        [csv.toJS].toJS,
        web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
      ),
    );
    web.HTMLAnchorElement()
      ..href = url
      ..download = filename
      ..click();
    // After the browser has taken it.
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return true;
  } on Object {
    return false;
  }
}
