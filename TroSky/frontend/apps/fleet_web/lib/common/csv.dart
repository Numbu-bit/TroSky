import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/telemetry.dart';
import '../l10n/app_localizations.dart';
import 'csv_saver_stub.dart'
    if (dart.library.js_interop) 'csv_saver_web.dart'
    as platform;

/// [rows] as CSV: quoted where needed, CRLF between rows, and a byte order
/// mark so Excel reads the accents and the cedi sign.
///
/// A value that a spreadsheet would run as a formula (it starts with =, +,
/// - or @, spaces before it or not, or a control character) gets a leading apostrophe: names and
/// makes are typed by people. A phone number (+233…) is text anyway.
String toCsv(List<List<String>> rows) {
  String cell(String value) {
    final safe = RegExp(r'^(\s*[=+\-@]|[\t\r\n])').hasMatch(value)
        ? "'$value"
        : value;
    return RegExp('[",;\r\n]').hasMatch(safe)
        ? '"${safe.replaceAll('"', '""')}"'
        : safe;
  }

  return '\uFEFF${[for (final row in rows) row.map(cell).join(',')].join('\r\n')}\r\n';
}

/// Hands a file to the browser's downloads. False when it can't.
typedef CsvSaver = bool Function(String filename, String csv);

final csvSaverProvider = Provider<CsvSaver>((ref) => platform.saveCsv);

/// Downloads [rows] as "trosky-[name]-2026-12-22.csv" and says so when the
/// browser refuses. [name] is also the telemetry's `list`.
void exportCsv(
  BuildContext context,
  WidgetRef ref, {
  required String name,
  required DateTime today,
  required List<List<String>> rows,
}) {
  final day =
      '${today.year}-${'${today.month}'.padLeft(2, '0')}-'
      '${'${today.day}'.padLeft(2, '0')}';
  final saved = ref.read(csvSaverProvider)(
    'trosky-$name-$day.csv',
    toCsv(rows),
  );
  ref
      .read(telemetryProvider)
      .emit(
        TelemetryEvent('fleet_exported', {
          'list': name,
          'rows': rows.length - 1,
          'saved': saved,
        }),
      );
  if (saved) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).exportFailed)),
  );
}
