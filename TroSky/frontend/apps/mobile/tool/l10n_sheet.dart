// The translators' sheet: English, French and the drafts, as one CSV.
//
//   dart run tool/l10n_sheet.dart export l10n_drafts/l10n_sheet.csv
//   dart run tool/l10n_sheet.dart import l10n_drafts/l10n_sheet.csv
//
// l10n_drafts/README.md says how it is used.

import 'dart:convert';
import 'dart:io';

const String englishArb = 'lib/l10n/app_en.arb';

/// The languages no native speaker has checked yet. French is in the app
/// already (decision 88); the others wait outside it.
const Map<String, String> draftArbs = {
  'fr': 'lib/l10n/app_fr.arb',
  'tw': 'l10n_drafts/app_tw.arb',
  'gaa': 'l10n_drafts/app_gaa.arb',
  'ee': 'l10n_drafts/app_ee.arb',
};

void main(List<String> args) {
  if (args.length != 2 || !{'export', 'import'}.contains(args.first)) {
    stderr.writeln('usage: l10n_sheet.dart export|import <file.csv>');
    exitCode = 64;
    return;
  }
  final english = readArb(englishArb);
  final sheet = File(args[1]);
  if (args.first == 'export') {
    final drafts = {
      for (final MapEntry(:key, :value) in draftArbs.entries)
        key: readArb(value),
    };
    // The mark tells Excel the file is UTF-8, so ɛ and ŋ survive.
    sheet.writeAsStringSync('\uFEFF${toCsv(sheetRows(english, drafts))}');
    stdout.writeln('${messages(english).length} lines in ${sheet.path}');
    return;
  }
  final (columns, problems) = readSheet(
    english,
    fromCsv(sheet.readAsStringSync()),
  );
  if (problems.isNotEmpty) {
    problems.forEach(stderr.writeln);
    stderr.writeln('Nothing was changed.');
    exitCode = 1;
    return;
  }
  for (final MapEntry(key: code, value: lines) in columns.entries) {
    final path = draftArbs[code]!;
    final notes = {
      for (final MapEntry(:key, :value) in readArb(path).entries)
        if (key.startsWith('@@')) key: value,
    };
    File(path).writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({...notes, ...lines})}\n',
    );
    stdout.writeln('$code: ${lines.length} lines');
  }
}

Map<String, Object?> readArb(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// An arb file's text, without its `@` notes.
Map<String, String> messages(Map<String, Object?> arb) => {
  for (final MapEntry(:key, :value) in arb.entries)
    if (!key.startsWith('@') && value is String) key: value,
};

/// A message, read: its `{names}`, and its plurals and selects with the
/// text of each case.
class MessageShape {
  final Set<String> names = {};
  final Map<String, ({String kind, Map<String, MessageShape> cases})> choices =
      {};
}

/// Reads [message], or throws a [FormatException] when a brace isn't closed.
MessageShape shapeOf(String message) {
  var at = 0;
  Never open() => throw const FormatException('has a brace that is not closed');

  String until(Set<String> stops) {
    final start = at;
    while (at < message.length && !stops.contains(message[at])) {
      at++;
    }
    if (at == message.length) open();
    return message.substring(start, at).trim();
  }

  // [nested]: the text of a case, which its own brace ends.
  MessageShape text({required bool nested}) {
    final shape = MessageShape();
    while (at < message.length) {
      final c = message[at++];
      if (c == '}') {
        if (nested) return shape;
        open();
      }
      if (c != '{') continue;
      final name = until(const {',', '{', '}'});
      if (message[at] == '{') open();
      if (message[at++] == '}') {
        shape.names.add(name);
        continue;
      }
      final kind = until(const {',', '{', '}'});
      if (message[at++] != ',') open();
      final cases = <String, MessageShape>{};
      while (true) {
        final label = until(const {'{', '}'});
        if (message[at++] == '}') {
          if (label.isNotEmpty) open();
          break;
        }
        cases[label] = text(nested: true);
      }
      shape.choices[name] = (kind: kind, cases: cases);
    }
    if (nested) open();
    return shape;
  }

  return text(nested: false);
}

/// What is wrong with [translation] of [english], or null.
String? problemWith(String english, String translation) {
  if (_formulaStart.hasMatch(translation) &&
      !english.startsWith(translation[0])) {
    return 'starts with "${translation[0]}", which a spreadsheet runs as a '
        'formula';
  }
  try {
    return _difference(shapeOf(english), shapeOf(translation));
  } on FormatException catch (e) {
    return e.message;
  }
}

String? _difference(MessageShape want, MessageShape got, [String where = '']) {
  String braces(Iterable<String> names) => '{${names.join('}, {')}}';
  final missing = {
    ...want.names.difference(got.names),
    ...want.choices.keys.where((name) => !got.choices.containsKey(name)),
  };
  if (missing.isNotEmpty) return 'is missing ${braces(missing)}$where';
  final unknown = {
    // A case may say the number its plural is about: `one{{count} place}`.
    ...got.names.difference({...want.names, ..._around(where)}),
    ...got.choices.keys.where((name) => !want.choices.containsKey(name)),
  };
  if (unknown.isNotEmpty) {
    return 'has ${braces(unknown)}$where, which the English does not';
  }
  for (final MapEntry(key: name, value: choice) in want.choices.entries) {
    final other = got.choices[name]!;
    if (other.kind != choice.kind) {
      return 'has {$name} as "${other.kind}", not "${choice.kind}"';
    }
    final needed = choice.kind == 'plural'
        // Languages have different plural forms; all have "other".
        ? const {'other'}
        : choice.cases.keys.toSet();
    final lost = needed.difference(other.cases.keys.toSet());
    if (lost.isNotEmpty) return 'is missing "${lost.join('", "')}" in {$name}';
    for (final MapEntry(key: label, value: shape) in other.cases.entries) {
      final from = choice.cases[label] ?? choice.cases['other'];
      if (from == null) return 'has "$label" in {$name}, which is not a case';
      final problem = _difference(from, shape, ' in "$label" of {$name}');
      if (problem != null) return problem;
    }
  }
  return null;
}

/// The plural or select a case belongs to, from its ` in "one" of {count}`.
Set<String> _around(String where) => {
  if (RegExp(r'\{(\w+)\}$').firstMatch(where) case final match?) match[1]!,
};

List<List<String>> sheetRows(
  Map<String, Object?> english,
  Map<String, Map<String, Object?>> drafts,
) => [
  ['key', 'english', 'what it is for', ...drafts.keys],
  for (final MapEntry(:key, :value) in messages(english).entries)
    [
      key,
      value,
      switch (english['@$key']) {
        {'description': final String text} => text,
        _ => '',
      },
      for (final draft in drafts.values) draft[key] as String? ?? '',
    ],
];

/// The filled-in columns by language, and everything wrong with them.
(Map<String, Map<String, String>>, List<String>) readSheet(
  Map<String, Object?> english,
  List<List<String>> rows,
) {
  final source = messages(english);
  final problems = <String>[];
  final header = rows.isEmpty ? const <String>[] : rows.first;
  if (header.isEmpty || header.first != 'key') {
    return (const {}, ['The first line must start with "key".']);
  }
  final columns = {
    for (final (i, name) in header.indexed)
      if (draftArbs.containsKey(name)) name: i,
  };
  final result = {for (final code in columns.keys) code: <String, String>{}};
  for (final row in rows.skip(1)) {
    final key = row.first;
    final from = source[key];
    if (from == null) {
      problems.add('$key: the app has no such line.');
      continue;
    }
    for (final MapEntry(key: code, value: i) in columns.entries) {
      final text = i < row.length ? row[i].trim() : '';
      if (text.isEmpty) continue;
      final problem = problemWith(from, text);
      if (problem != null) problems.add('$key ($code): $problem.');
      // A space at an end joins the line to the one beside it.
      result[code]![key] =
          '${_startSpace.stringMatch(from)}$text${_endSpace.stringMatch(from)}';
    }
  }
  return (result, problems);
}

final RegExp _startSpace = RegExp(r'^\s*');
final RegExp _endSpace = RegExp(r'\s*$');

/// What makes Excel and Google Sheets run a cell instead of showing it.
final RegExp _formulaStart = RegExp(r'^[=+\-@\t\r]');

/// A cell that starts like a formula goes out with a `'` before it, which
/// makes it text; [fromCsv] takes the `'` off again.
String toCsv(List<List<String>> rows) => [
  for (final row in rows)
    '${row.map((cell) {
      final text = _formulaStart.hasMatch(cell) ? "'$cell" : cell;
      return '"${text.replaceAll('"', '""')}"';
    }).join(',')}\r\n',
].join();

List<List<String>> fromCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    final text = cell.toString();
    row.add(
      text.startsWith("'") && _formulaStart.hasMatch(text.substring(1))
          ? text.substring(1)
          : text,
    );
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.length > 1 || row.first.isNotEmpty) rows.add(row);
    row = [];
  }

  final start = text.startsWith('\uFEFF') ? 1 : 0;
  for (var i = start; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write(c);
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      endCell();
    } else if (c == '\n') {
      endRow();
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}
