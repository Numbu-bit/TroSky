import 'package:intl/intl.dart';

/// An amount written the English way ("₵1,000.50") as [language] writes it:
/// "1 000,50 ₵" in French, where "1,000" would read as one (decision 88).
/// Only for showing: the API and the amount fields keep the point.
///
/// [language] is the app's when not given.
String moneyText(String english, {String? language}) {
  if ((language ?? Intl.defaultLocale)?.split('_').first != 'fr') {
    return english;
  }
  final parts = RegExp(r'^(-?)₵([\d,]+)(?:\.(\d+))?$').firstMatch(english);
  if (parts == null) return english;
  // No-break spaces, so an amount never splits over two lines.
  final whole = parts[2]!
      .replaceAll(',', '')
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '\u00A0');
  final cents = parts[3] == null ? '' : ',${parts[3]}';
  return '${parts[1]}$whole$cents\u00A0₵';
}
