// The translators' sheet: English and the drafts, as one CSV.
//
//   dart run tool/l10n_sheet.dart export l10n_drafts/l10n_sheet.csv
//   dart run tool/l10n_sheet.dart import l10n_drafts/l10n_sheet.csv
//
// l10n_drafts/README.md says how it is used.

import 'dart:convert';
import 'dart:io';

const String englishArb = 'lib/l10n/app_en.arb';
const Map<String, String> draftArbs = {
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

/// The names in a message's braces: `{count, plural, …}` and `{route}`.
Set<String> placeholders(String message) => {
  for (final match in RegExp(r'\{\s*(\w+)\s*[,}]').allMatches(message))
    match[1]!,
};

/// What is wrong with [translation] of [english], or null.
String? problemWith(String english, String translation) {
  final want = placeholders(english);
  final got = placeholders(translation);
  // A plural's cases are braces too: `one{seat}` reads as a name there, so
  // only names the English has are compared.
  final missing = want.difference(got);
  if (missing.isNotEmpty) return 'is missing {${missing.join('}, {')}}';
  final unknown = got.difference(want);
  if (unknown.isNotEmpty && !english.contains(', plural,')) {
    return 'has {${unknown.join('}, {')}}, which the English does not';
  }
  if ('{'.allMatches(translation).length !=
      '}'.allMatches(translation).length) {
    return 'has a brace that is not closed';
  }
  return null;
}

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
      result[code]![key] = text;
    }
  }
  return (result, problems);
}

String toCsv(List<List<String>> rows) => [
  for (final row in rows)
    '${row.map((cell) => '"${cell.replaceAll('"', '""')}"').join(',')}\r\n',
].join();

List<List<String>> fromCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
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
