import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// For amount fields: in French a comma is the decimal sign and the one the
/// keyboard offers. Filtered out, "10,50" would become 1050; this makes it
/// 10.50 (decision 88). Goes before the field's own filter.
List<TextInputFormatter> decimalCommaFormatters(BuildContext context) => [
  if (Localizations.localeOf(context).languageCode == 'fr')
    const _CommaAsPoint(),
];

class _CommaAsPoint extends TextInputFormatter {
  const _CommaAsPoint();

  // One character for one, so the cursor stays where it is.
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.replaceAll(',', '.'));
}
