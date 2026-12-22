import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/appearance.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _Store implements AppearanceStore {
  _Store([this.saved]);
  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String value) async => saved = value;
}

class _Broken implements AppearanceStore {
  @override
  Future<String?> read() async => throw StateError('no storage');

  @override
  Future<void> write(String value) async => throw StateError('no storage');
}

ProviderContainer _container(AppearanceStore store, {bool enabled = true}) {
  final container = ProviderContainer(
    overrides: [
      darkModeEnabledProvider.overrideWithValue(enabled),
      appearanceStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Light or dark, and where it is kept (decision 85).
void main() {
  test('off: always light, even on a dark phone with dark saved', () async {
    final container = _container(_Store('dark'), enabled: false);
    expect(container.read(appearanceProvider), ThemeMode.light);
    await pumpEventQueue();
    final mode = container.read(appearanceProvider);
    expect(mode, ThemeMode.light);
    expect(isDarkAppearance(mode, Brightness.dark), isFalse);
  });

  test('on in every build, and light until something is chosen', () async {
    expect(darkModeEnabled, isTrue);
    final container = _container(_Store())..read(appearanceProvider);
    await pumpEventQueue();
    final mode = container.read(appearanceProvider);
    expect(mode, ThemeMode.light);
    expect(isDarkAppearance(mode, Brightness.dark), isFalse);
  });

  test('same as my phone: follows it', () async {
    final container = _container(_Store('system'))..read(appearanceProvider);
    await pumpEventQueue();
    final mode = container.read(appearanceProvider);
    expect(mode, ThemeMode.system);
    expect(isDarkAppearance(mode, Brightness.dark), isTrue);
    expect(isDarkAppearance(mode, Brightness.light), isFalse);
  });

  test('the choice is saved and read back', () async {
    final store = _Store();
    await _container(
      store,
    ).read(appearanceProvider.notifier).choose(ThemeMode.dark);
    expect(store.saved, 'dark');

    final next = _container(store)..read(appearanceProvider);
    await pumpEventQueue();
    expect(next.read(appearanceProvider), ThemeMode.dark);
  });

  test('broken storage or an unknown value: light', () async {
    for (final store in [_Broken(), _Store('sepia')]) {
      final container = _container(store)..read(appearanceProvider);
      await pumpEventQueue();
      expect(container.read(appearanceProvider), ThemeMode.light);
    }
    final container = _container(_Broken());
    await container.read(appearanceProvider.notifier).choose(ThemeMode.dark);
    expect(container.read(appearanceProvider), ThemeMode.dark);
  });

  test('storage that does not open: light, no crash', () async {
    final container = ProviderContainer(
      overrides: [
        appearanceStoreProvider.overrideWith((_) => throw StateError('none')),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(appearanceProvider), ThemeMode.light);
    await pumpEventQueue();
    expect(container.read(appearanceProvider), ThemeMode.light);
  });

  testWidgets('the sheet: choosing Dark applies at once', (tester) async {
    final container = _container(_Store('light'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => TroskyAppearanceScope(
            dark: isDarkAppearance(
              ref.watch(appearanceProvider),
              Brightness.light,
            ),
            builder: (_) => MaterialApp(
              theme: TroskyTheme.current(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAppearanceSheet(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Same as my phone'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(appearanceProvider), ThemeMode.dark);
    expect(TroskyColors.isDark, isTrue);
    // Still open, so the choice can be seen and changed.
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(TroskyColors.isDark, isFalse);
  });
}
