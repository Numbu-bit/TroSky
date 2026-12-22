import 'package:flutter_test/flutter_test.dart';

import '../../tool/l10n_sheet.dart';

/// The translation drafts and the translators' sheet (decision 86).
void main() {
  final english = readArb(englishArb);

  test('drafts: known lines, the same braces, and still marked unchecked', () {
    for (final MapEntry(key: code, value: path) in draftArbs.entries) {
      final draft = readArb(path);
      expect(draft['@@locale'], code);
      expect(draft['@@x-status'], 'needs-native-speaker-check');
      for (final MapEntry(:key, :value) in messages(draft).entries) {
        final from = messages(english)[key];
        expect(from, isNotNull, reason: '$code $key');
        expect(problemWith(from!, value), isNull, reason: '$code $key');
      }
    }
  });

  test('a sheet comes back as it went out', () {
    final drafts = {
      for (final MapEntry(:key, :value) in draftArbs.entries)
        key: readArb(value),
    };
    final rows = sheetRows(english, drafts);
    final back = fromCsv('\uFEFF${toCsv(rows)}');
    expect(back, rows);
    final (columns, problems) = readSheet(english, back);
    expect(problems, isEmpty);
    for (final code in drafts.keys) {
      expect(columns[code], messages(drafts[code]!));
    }
  });

  test('every English line passes its own check', () {
    messages(english).forEach(
      (key, text) => expect(problemWith(text, text), isNull, reason: key),
    );
  });

  test('a lost, made-up or open brace is refused', () {
    expect(problemWith('Hi {name}', 'Akwaaba {name}'), isNull);
    expect(problemWith('Hi {name}', 'Akwaaba'), contains('missing {name}'));
    expect(problemWith('Hi {name}', 'Akwaaba {name} {x}'), contains('{x}'));
    expect(problemWith('Hi {name}', 'Akwaaba {name} {'), contains('brace'));
    final (_, problems) = readSheet(
      {'hello': 'Hi {name}'},
      [
        ['key', 'english', 'what it is for', 'tw'],
        ['hello', 'Hi {name}', '', 'Akwaaba'],
        ['gone', 'x', '', 'y'],
      ],
    );
    expect(problems, hasLength(2));
  });
}
