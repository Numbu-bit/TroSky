// P-28 Language. With one language in the build it only shows it; with
// more (decision 86) it lets people pick.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/app_language.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';

class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryProvider)
          .emit(TelemetryEvent('profile_language_opened'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locales = ref.watch(appLocalesProvider);
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(title: Text(l10n.languageTitle)),
        body: SafeArea(
          child: locales.length > 1
              ? _Picker(locales: locales)
              : Padding(
                  padding: const EdgeInsets.all(TroskySpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: l10n.languageCurrentSemantics,
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.all(TroskySpacing.s16),
                          decoration: BoxDecoration(
                            color: TroskyColors.surface,
                            borderRadius: BorderRadius.circular(
                              TroskyRadii.r12,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.language_outlined,
                                color: TroskyColors.textPrimary,
                              ),
                              const SizedBox(width: TroskySpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.languageEnglishName,
                                      style: TroskyTypography.body14SemiBold
                                          .copyWith(
                                            color: TroskyColors.textPrimary,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.languageEnglishCode,
                                      style: TroskyTypography.body12Regular
                                          .copyWith(
                                            color: TroskyColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: TroskySpacing.s8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: TroskyColors.green,
                                  borderRadius: BorderRadius.circular(
                                    TroskyRadii.r12,
                                  ),
                                ),
                                child: Text(
                                  l10n.languageCurrentPill,
                                  style: TroskyTypography.body12SemiBold
                                      .copyWith(color: TroskyColors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s16),
                      Text(
                        l10n.languageMoreComingSoon,
                        textAlign: TextAlign.center,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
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

/// Every language under its own name. A tap changes the app at once.
class _Picker extends ConsumerWidget {
  const _Picker({required this.locales});

  final List<Locale> locales;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      children: [
        Material(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
          clipBehavior: Clip.antiAlias,
          child: RadioGroup<String>(
            groupValue: Localizations.localeOf(context).languageCode,
            onChanged: (code) {
              if (code == null) return;
              final locale = locales.firstWhere((l) => l.languageCode == code);
              unawaited(ref.read(languageProvider.notifier).choose(locale));
            },
            child: Column(
              children: [
                for (final locale in locales)
                  RadioListTile<String>(
                    value: locale.languageCode,
                    title: Text(
                      languageName(locale),
                      style: TroskyTypography.body14SemiBold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
