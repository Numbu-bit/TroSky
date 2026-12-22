import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../application/home_providers.dart';

/// Says why my-location found nothing, with the phone's settings one tap
/// away where they can help. Nothing to say when it worked.
void showLocateProblem(
  BuildContext context,
  WidgetRef ref,
  LocateOutcome outcome,
) {
  final l10n = AppLocalizations.of(context);
  final service = ref.read(locationServiceProvider);
  final (message, action) = switch (outcome) {
    LocateOutcome.located => (null, null),
    // The person just said no to the phone's dialog: nothing to add.
    LocateOutcome.denied => (null, null),
    LocateOutcome.notFound => (l10n.homeLocationNotFound, null),
    LocateOutcome.blocked => (
      l10n.homeLocationBlocked,
      service.openAppSettings,
    ),
    LocateOutcome.serviceOff => (
      l10n.homeLocationServiceOff,
      service.openLocationSettings,
    ),
  };
  if (message == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action == null
            ? null
            : SnackBarAction(
                label: l10n.homeOpenSettings,
                onPressed: () => unawaited(action()),
              ),
      ),
    );
}
