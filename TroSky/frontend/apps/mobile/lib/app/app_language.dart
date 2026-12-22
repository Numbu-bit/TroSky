import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import 'telemetry.dart';

/// The languages this build has (decision 86): one per `.arb` file in
/// lib/l10n, so English and French (decision 88). The Twi, Ga and Ewe drafts wait in
/// apps/mobile/l10n_drafts, outside the build, until a native speaker has
/// checked them. A provider, so tests can add one.
final appLocalesProvider = Provider<List<Locale>>(
  (ref) => AppLocalizations.supportedLocales,
);

/// A language's own name, as its speakers look for it in a list. Never
/// translated; the code itself for one that isn't here yet.
String languageName(Locale locale) => switch (locale.languageCode) {
  'en' => 'English',
  'fr' => 'Français',
  'tw' => 'Twi',
  'gaa' => 'Gã',
  'ee' => 'Eʋegbe',
  final code => code,
};

/// The app's text and Flutter's own (dates, "Cancel" in a dialog, the copy
/// menu). Flutter has none in Twi, Ga or Ewe and would crash; those parts
/// stay in English.
final List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  for (final delegate in AppLocalizations.localizationsDelegates)
    EnglishFallbackDelegate(delegate),
  const DateLanguageDelegate(),
];

/// [inner], or its English for a language it doesn't have.
class EnglishFallbackDelegate extends LocalizationsDelegate<dynamic> {
  const EnglishFallbackDelegate(this.inner);

  final LocalizationsDelegate<dynamic> inner;

  // What `Localizations` looks the text up by.
  @override
  Type get type => inner.type;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<dynamic> load(Locale locale) =>
      inner.load(inner.isSupported(locale) ? locale : const Locale('en'));

  @override
  bool shouldReload(EnglishFallbackDelegate old) => inner != old.inner;
}

/// The language for a `DateFormat`: the app's, or English for one without
/// month and day names (Twi, Ga, Ewe), where `DateFormat` would crash.
String dateLocale(AppLocalizations l10n) {
  final name = l10n.localeName;
  return name == 'en' || DateFormat.localeExists(name) ? name : 'en';
}

/// Makes `DateFormat` without a locale follow the app's language, so "Tue 22
/// Dec" is "mar. 22 déc." in French. English where Flutter has no dates.
class DateLanguageDelegate extends LocalizationsDelegate<DateLanguage> {
  const DateLanguageDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<DateLanguage> load(Locale locale) {
    final code = GlobalMaterialLocalizations.delegate.isSupported(locale)
        ? locale.languageCode
        : 'en';
    Intl.defaultLocale = code;
    return SynchronousFuture(DateLanguage(code));
  }

  @override
  bool shouldReload(DateLanguageDelegate old) => false;
}

/// The language dates are in.
class DateLanguage {
  const DateLanguage(this.code);

  final String code;
}

/// Where the choice is kept: on this phone, not on the account.
abstract interface class LanguageStore {
  Future<String?> read();
  Future<void> write(String languageCode);
}

class SharedPreferencesLanguageStore implements LanguageStore {
  SharedPreferencesLanguageStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const String key = 'trosky.language';

  @override
  Future<String?> read() => _prefs.getString(key);

  @override
  Future<void> write(String languageCode) =>
      _prefs.setString(key, languageCode);
}

final languageStoreProvider = Provider<LanguageStore>(
  (ref) => SharedPreferencesLanguageStore(SharedPreferencesAsync()),
);

/// The language picked on the Language screen. Null until one is: Flutter
/// then takes the phone's language if the app has it, and English if not.
class LanguageController extends Notifier<Locale?> {
  bool _chosen = false;

  @override
  Locale? build() {
    final locales = ref.watch(appLocalesProvider);
    // One language: nothing to choose, so nothing to read.
    if (locales.length > 1) unawaited(_load(locales));
    return null;
  }

  Future<void> _load(List<Locale> locales) async {
    try {
      final code = await ref.read(languageStoreProvider).read();
      if (code == null || _chosen || !ref.mounted) return;
      // A language that was taken out again leaves the phone's.
      state = locales.where((l) => l.languageCode == code).firstOrNull;
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Language not read: ${e.runtimeType}');
    }
  }

  Future<void> choose(Locale locale) async {
    _chosen = true;
    state = locale;
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('profile_language_set', {
            'language': locale.languageCode,
          }),
        );
    try {
      await ref.read(languageStoreProvider).write(locale.languageCode);
    } on Object catch (e) {
      // Not saved: it holds until the app closes.
      if (kDebugMode) debugPrint('Language not saved: ${e.runtimeType}');
    }
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale?>(
  LanguageController.new,
);
