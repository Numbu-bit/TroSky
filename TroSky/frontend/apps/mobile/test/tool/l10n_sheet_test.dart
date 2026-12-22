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

  test('spaces at the ends of a line stay, also when a cell lost them', () {
    final (columns, problems) = readSheet(
      {'before': 'Your ', 'after': ' number', 'plain': 'Pay'},
      [
        ['key', 'english', 'what it is for', 'fr'],
        ['before', 'Your ', '', 'Votre'],
        ['after', ' number', '', 'numéro '],
        ['plain', 'Pay', '', ' Payer '],
      ],
    );
    expect(problems, isEmpty);
    expect(columns['fr'], {
      'before': 'Votre ',
      'after': ' numéro',
      'plain': 'Payer',
    });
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

  test('a brace lost from one case of a plural or select is refused', () {
    const seats = '{count, plural, one{1 seat} other{{count} seats}}';
    for (final fine in [
      '{count, plural, one{{count} place} other{{count} places}}',
      '{count, plural, one{1} many{{count} de} other{{count} places}}',
      '{count, plural, other{{count} places}}',
    ]) {
      expect(problemWith(seats, fine), isNull, reason: fine);
    }
    for (final (bad, why) in [
      ('{count, plural, one{1 place} other{places}}', 'missing {count}'),
      ('{count, plural, one{1} many{de} other{{count}}}', 'in "many"'),
      ('{count, plural, one{1 place}}', 'missing "other"'),
      ('{count, plural, one{1} other{{count} {x}}}', '{x}'),
      ('{count, select, one{1} other{{count}}}', '"select"'),
      ('{count} places', 'missing {count}'),
      ('{count, plural, one{1} other{{count}}', 'brace'),
    ]) {
      expect(problemWith(seats, bad), contains(why), reason: bad);
    }
    const paid =
        '{how, select, cash{{amount} in cash} other{{amount} by {how}}}';
    expect(problemWith(paid, paid), isNull);
    expect(
      problemWith(paid, '{how, select, cash{cash} other{{amount} {how}}}'),
      contains('missing {amount} in "cash"'),
    );
    expect(
      problemWith(paid, '{how, select, other{{amount} {how}}}'),
      contains('missing "cash"'),
    );
    // Every real line with something to fill in: emptied, it is refused.
    messages(english).forEach((key, text) {
      if (text.contains('{')) {
        expect(problemWith(text, 'x'), contains('missing'), reason: key);
      }
    });
  });

  test('a cell a spreadsheet would run goes out as text', () {
    for (final cell in ['=1+1', '+ Add', '-5', '@SUM(A1)', '\t=1']) {
      final csv = toCsv([
        ['key', cell],
      ]);
      expect(csv, contains('"\'$cell"'));
      expect(fromCsv(csv), [
        ['key', cell],
      ]);
    }
    expect(
      fromCsv(
        toCsv([
          ["'tis", 'x'],
        ]),
      ),
      [
        ["'tis", 'x'],
      ],
    );
    expect(problemWith('Pay', '=HYPERLINK("x")'), contains('formula'));
    expect(problemWith('+ Add', '+ Fa ka ho'), isNull);
    expect(problemWith('+ Add', '=1+1'), contains('formula'));
  });
}
