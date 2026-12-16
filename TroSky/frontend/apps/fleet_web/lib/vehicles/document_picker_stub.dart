import 'document_picker.dart';

/// Off the web (tests): nothing to choose from.
class BrowserDocumentPicker implements DocumentPicker {
  @override
  Future<PickedDocument?> pick() async => null;
}
