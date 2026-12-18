import 'dart:js_interop';

extension type _Navigator._(JSObject _) implements JSObject {
  external bool get onLine;
}

@JS('navigator')
external _Navigator get _navigator;

/// The browser's own answer (`navigator.onLine`): false when it has no
/// network at all. True doesn't promise the internet works.
bool browserOnline() => _navigator.onLine;
