import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';
import 'telemetry.dart';

/// Whether Profile has the Appearance row and the app can go dark. On since
/// decision 87; `--dart-define=DARK_MODE_ENABLED=false` takes it out.
const bool darkModeEnabled = bool.fromEnvironment(
  'DARK_MODE_ENABLED',
  defaultValue: true,
);

/// [darkModeEnabled], as a provider so tests can turn it off.
final darkModeEnabledProvider = Provider<bool>((ref) => darkModeEnabled);

/// Where the choice is kept: on this phone, not on the account.
abstract interface class AppearanceStore {
  Future<String?> read();
  Future<void> write(String value);
}

class SharedPreferencesAppearanceStore implements AppearanceStore {
  SharedPreferencesAppearanceStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const String key = 'trosky.appearance';

  @override
  Future<String?> read() => _prefs.getString(key);

  @override
  Future<void> write(String value) => _prefs.setString(key, value);
}

final appearanceStoreProvider = Provider<AppearanceStore>(
  (ref) => SharedPreferencesAppearanceStore(SharedPreferencesAsync()),
);

/// Light, dark, or as the phone is set. Light until someone picks another,
/// also on a dark phone: today's colours are the app's default (decision 87).
class AppearanceController extends Notifier<ThemeMode> {
  bool _chosen = false;

  @override
  ThemeMode build() {
    if (ref.watch(darkModeEnabledProvider)) {
      unawaited(_load());
    }
    return ThemeMode.light;
  }

  Future<void> _load() async {
    try {
      // Read in here: opening the storage can fail too.
      final store = ref.read(appearanceStoreProvider);
      final saved = ThemeMode.values.asNameMap()[await store.read()];
      if (saved != null && !_chosen && ref.mounted) state = saved;
    } on Object {
      // Unreadable storage: stay light.
    }
  }

  Future<void> choose(ThemeMode mode) async {
    _chosen = true;
    state = mode;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('profile_appearance_set', {'mode': mode.name}));
    try {
      await ref.read(appearanceStoreProvider).write(mode.name);
    } on Object {
      // Not saved: it holds until the app closes.
    }
  }
}

final appearanceProvider = NotifierProvider<AppearanceController, ThemeMode>(
  AppearanceController.new,
);

/// Whether [mode] is dark on a phone set to [phone].
bool isDarkAppearance(ThemeMode mode, Brightness phone) => switch (mode) {
  ThemeMode.light => false,
  ThemeMode.dark => true,
  ThemeMode.system => phone == Brightness.dark,
};

/// Light, Dark or the phone's setting. Applies at once and stays open, so
/// the choice can be seen and changed.
Future<void> showAppearanceSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _AppearanceSheet(),
    );

class _AppearanceSheet extends ConsumerWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: TroskyColors.surface,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
          child: RadioGroup<ThemeMode>(
            groupValue: ref.watch(appearanceProvider),
            onChanged: (mode) {
              if (mode == null) return;
              unawaited(ref.read(appearanceProvider.notifier).choose(mode));
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s20,
                    vertical: TroskySpacing.s8,
                  ),
                  child: Text(
                    l10n.appearanceTitle,
                    style: TroskyTypography.heading18ExtraBold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                ),
                for (final (mode, label) in [
                  (ThemeMode.light, l10n.appearanceLight),
                  (ThemeMode.dark, l10n.appearanceDark),
                  (ThemeMode.system, l10n.appearanceSystem),
                ])
                  RadioListTile<ThemeMode>(
                    value: mode,
                    title: Text(
                      label,
                      style: TroskyTypography.body14Medium.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
