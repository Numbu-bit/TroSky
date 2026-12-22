import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mobile/app/app_language.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/l10n/app_localizations_en.dart';
import 'package:mobile/passenger/account/presentation/language_screen.dart';

class _Store implements LanguageStore {
  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String languageCode) async => saved = languageCode;
}

const _en = Locale('en');
const _fr = Locale('fr');
const _tw = Locale('tw');
const _gaa = Locale('gaa');

/// Languages (decisions 86 and 88): English and French, ready for more.
void main() {
  late _Store store;
  setUp(() => store = _Store());

  Future<ProviderContainer> open(
    WidgetTester tester,
    List<Locale>? locales,
  ) async {
    final container = ProviderContainer(
      overrides: [
        if (locales != null) appLocalesProvider.overrideWithValue(locales),
        languageStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(languageProvider),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: ref.watch(appLocalesProvider),
            home: const LanguageScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Locale shown(WidgetTester tester) =>
      Localizations.localeOf(tester.element(find.byType(LanguageScreen)));

  test('English, then French', () {
    expect(AppLocalizations.supportedLocales, [_en, _fr]);
  });

  testWidgets('one language: shown, nothing to pick', (tester) async {
    store.saved = 'tw';
    await open(tester, const [_en]);
    expect(find.text('English'), findsOneWidget);
    expect(find.byType(RadioListTile<String>), findsNothing);
    expect(shown(tester), _en);
  });

  testWidgets('more: picked at once, saved, and still picked next time', (
    tester,
  ) async {
    await open(tester, const [_en, _tw, _gaa]);
    expect(shown(tester), _en);
    expect(find.text('Twi'), findsOneWidget);
    await tester.tap(find.text('Gã'));
    await tester.pumpAndSettle();
    expect(shown(tester), _gaa);
    expect(store.saved, 'gaa');
    // Flutter has no Ga: its own words, and lines not translated yet, are
    // English instead of a crash.
    expect(tester.takeException(), isNull);
    expect(find.text('Language'), findsOneWidget);
    final context = tester.element(find.byType(LanguageScreen));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Cancel');

    await tester.pumpWidget(const SizedBox());
    await open(tester, const [_en, _tw, _gaa]);
    expect(shown(tester), _gaa);
  });

  testWidgets('a saved language that is gone: back to English', (tester) async {
    store.saved = 'gaa';
    final container = await open(tester, const [_en, _tw]);
    expect(container.read(languageProvider), isNull);
    expect(shown(tester), _en);
  });

  testWidgets('dates: English for a language without month names', (
    tester,
  ) async {
    // Loads the date names, as the app does.
    await open(tester, null);
    final at = DateTime(2026, 12, 22);
    for (final (name, date) in [
      ('en', 'Tue 22 Dec'),
      ('fr', 'mar. 22 déc.'),
      ('tw', 'Tue 22 Dec'),
      ('gaa', 'Tue 22 Dec'),
      ('ee', 'Tue 22 Dec'),
    ]) {
      final locale = dateLocale(_Named(name));
      expect(DateFormat('EEE d MMM', locale).format(at), date, reason: name);
    }
  });
}

class _Named extends AppLocalizationsEn {
  _Named(super.locale);
}
