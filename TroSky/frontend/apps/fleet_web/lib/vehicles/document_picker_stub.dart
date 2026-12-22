import 'document_picker.dart';

/// Off the web (tests): nothing to choose from.
class BrowserDocumentPicker implements DocumentPicker {
  @override
  Future<PickedDocument?> pick({void Function()? onPreparing}) async => null;
}
