import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mobile/app/amount_input.dart';
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/money_text.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/presentation/language_screen.dart';

class _Store implements LanguageStore {
  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String languageCode) async => saved = languageCode;
}

Map<String, String> _lines(String path) => {
  for (final MapEntry(:key, :value)
      in (jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>)
          .entries)
    if (!key.startsWith('@')) key: value as String,
};

/// The names used in a text, and in each case of its plurals: "" for the
/// text around them, `count one` for a case.
Map<String, Set<String>> _names(String text) {
  final found = <String, Set<String>>{'': {}};
  void read(String part, String at) {
    var i = 0;
    while (i < part.length) {
      if (part[i] != '{') {
        i++;
        continue;
      }
      var depth = 1;
      var end = i + 1;
      while (depth > 0) {
        if (part[end] == '{') depth++;
        if (part[end] == '}') depth--;
        end++;
      }
      final inner = part.substring(i + 1, end - 1);
      final choice = RegExp(r'^(\w+), (?:plural|select),').firstMatch(inner);
      if (choice == null) {
        (found[at] ??= {}).add(inner);
      } else {
        var k = choice.end;
        while (k < inner.length) {
          final open = inner.indexOf('{', k);
          if (open < 0) break;
          final name = inner.substring(k, open).trim();
          var d = 1;
          var e = open + 1;
          while (d > 0) {
            if (inner[e] == '{') d++;
            if (inner[e] == '}') d--;
            e++;
          }
          // "=1" and "one" are the same case, said two ways.
          final key = '${choice[1]} ${name == '=1' ? 'one' : name}';
          found[key] = {};
          read(inner.substring(open + 1, e - 1), key);
          k = e;
        }
      }
      i = end;
    }
  }

  read(text, '');
  return found;
}

/// French (decision 88).
void main() {
  final english = _lines('lib/l10n/app_en.arb');
  final french = _lines('lib/l10n/app_fr.arb');

  test('every line is there, with its names in every plural case', () {
    expect(french.keys.toSet(), english.keys.toSet());
    for (final MapEntry(:key, :value) in english.entries) {
      final want = _names(value);
      final got = _names(french[key]!);
      expect(got.keys.toSet(), want.keys.toSet(), reason: key);
      for (final part in want.keys) {
        expect(got[part], containsAll(want[part]!), reason: '$key $part');
        // French may also say the number where English writes "1".
        expect(
          got[part]!.difference(want[part]!),
          anyOf(isEmpty, {part.split(' ').first}),
          reason: '$key $part',
        );
      }
    }
  });

  Future<void> open(WidgetTester tester, _Store store, Widget home) async {
    addTearDown(() => Intl.defaultLocale = null);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [languageStoreProvider.overrideWithValue(store)],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(languageProvider),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: ref.watch(appLocalesProvider),
            home: home,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String day() => DateFormat('EEE d MMM').format(DateTime(2026, 12, 22));

  testWidgets('picked on the Language screen: texts, buttons and dates', (
    tester,
  ) async {
    final store = _Store();
    await open(tester, store, const LanguageScreen());
    expect(day(), 'Tue 22 Dec');
    expect(
      tester.getTopLeft(find.text('English')).dy,
      lessThan(tester.getTopLeft(find.text('Français')).dy),
    );

    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    expect(find.text('Langue'), findsOneWidget);
    expect(day(), 'mar. 22 déc.');
    final context = tester.element(find.byType(LanguageScreen));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Annuler');
    expect(store.saved, 'fr');

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(day(), 'Tue 22 Dec');
  });

  testWidgets('a phone set to French opens in French', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'TG')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await open(tester, _Store(), const LanguageScreen());
    expect(find.text('Langue'), findsOneWidget);
  });

  testWidgets('a phone in a language we lack opens in English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ak', 'GH')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await open(tester, _Store(), const LanguageScreen());
    expect(find.text('Language'), findsOneWidget);
  });

  for (final (code, want) in [('fr', '10.50'), ('en', '10,50')]) {
    testWidgets('$code: "10,50" typed as an amount is $want', (tester) async {
      final text = TextEditingController();
      addTearDown(text.dispose);
      await open(
        tester,
        _Store()..saved = code,
        Material(
          child: Builder(
            builder: (context) => TextField(
              controller: text,
              inputFormatters: decimalCommaFormatters(context),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '10,50');
      expect(text.text, want);
    });
  }

  test('the emergency text is in English too: its reader may not know '
      'French', () {
    final fr = lookupAppLocalizations(const Locale('fr'));
    for (final body in [
      fr.sosTextBody,
      fr.sosTextBodyWithPlace('L'),
      fr.sosTextBodyWithOldPlace('08:30', 'L'),
    ]) {
      expect(body, startsWith('I need help. Please call me now.'));
      expect(body, contains("J'ai besoin d'aide."));
      // Outside the basic SMS alphabet: one of these triples the parts sent.
      expect(body, isNot(matches(RegExp('[’\u00a0\u202f]'))));
    }
  });

  test('amounts are shown the French way, and only in French', () {
    String fr(String text) => moneyText(text, language: 'fr');
    expect(fr('₵1,000.50'), '1\u00A0000,50\u00A0₵');
    expect(fr('₵1234567.00'), '1\u00A0234\u00A0567,00\u00A0₵');
    expect(fr('-₵14'), '-14\u00A0₵');
    expect(fr('…'), '…');
    expect(moneyText('₵1,000.50', language: 'en'), '₵1,000.50');
    final l10n = lookupAppLocalizations(const Locale('fr'));
    expect(l10n.walletTopUpAmountError, contains(fr('₵1,000')));
    expect(l10n.driverWithdrawNote, contains(fr('₵0.00')));
  });

  test('zero and one are singular', () {
    final l10n = lookupAppLocalizations(const Locale('fr'));
    expect(l10n.resultsSeats(0), '0 place');
    expect(l10n.resultsSeats(1), '1 place');
    expect(l10n.resultsSeats(2), '2 places');
  });
}
