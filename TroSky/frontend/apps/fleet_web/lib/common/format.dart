import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

/// "86,420.50" from the backend's decimal string "86420.5", without a
/// double (money is never a double). Null for a value that isn't a
/// plain decimal.
String? groupedDecimal(String value, {int places = 2}) {
  final match = RegExp(r'^(-?)(\d+)(?:\.(\d+))?$').firstMatch(value.trim());
  if (match == null) return null;
  final sign = match.group(1)!;
  final whole = match.group(2)!.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  var fraction = match.group(3) ?? '';
  // Display only: cut, not rounded, past [places] (the backend sends 2).
  fraction = fraction.padRight(places, '0').substring(0, places);
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return places == 0 ? '$sign$grouped' : '$sign$grouped.$fraction';
}

/// "₵86,420.50"; the raw string if it doesn't parse.
String cedis(AppLocalizations l10n, String amount) =>
    l10n.priceCedis(groupedDecimal(amount) ?? amount);

/// "1,248".
String count(int value) => NumberFormat.decimalPattern('en').format(value);

/// "14:05" today, "Tue 14 Dec, 14:05" another day, in local time.
String when(AppLocalizations l10n, DateTime at, {DateTime? now}) {
  final local = at.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final time = DateFormat.Hm().format(local);
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay
      ? l10n.todayAt(time)
      : l10n.dayAt(DateFormat('EEE d MMM').format(local), time);
}

/// "15 Jan 2027".
String date(DateTime at) => DateFormat('d MMM y').format(at);

/// The backend's decimal string "86420.5" in pesewas (8642050), so sums
/// and shares need no double. Null for a value that isn't a plain decimal.
int? pesewas(String value) {
  final match = RegExp(
    r'^(-?)(\d{1,12})(?:\.(\d+))?$',
  ).firstMatch(value.trim());
  if (match == null) return null;
  final fraction = (match.group(3) ?? '').padRight(2, '0').substring(0, 2);
  final amount = int.parse(match.group(2)!) * 100 + int.parse(fraction);
  return match.group(1) == '-' ? -amount : amount;
}

/// 8642050 pesewas as the decimal string "86420.50".
String fromPesewas(int amount) {
  final sign = amount < 0 ? '-' : '';
  final abs = amount.abs();
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}
