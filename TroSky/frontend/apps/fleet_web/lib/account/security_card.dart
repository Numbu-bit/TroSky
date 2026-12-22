import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/providers.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../l10n/app_localizations.dart';
import 'change_password_dialog.dart';
import 'security_providers.dart';

/// F-12, Security (derived from the console's cards): change the password,
/// and the phones and browsers signed in to this account, each of which
/// can be signed out (audit 06, #3).
class SecurityCard extends ConsumerStatefulWidget {
  const SecurityCard({super.key});

  /// More sessions than this wait behind "Show all".
  static const shortList = 5;

  @override
  ConsumerState<SecurityCard> createState() => _SecurityCardState();
}

class _SecurityCardState extends ConsumerState<SecurityCard> {
  final Set<String> _busy = {};
  bool _all = false;

  Future<bool> _confirm(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => FleetDialog(
          title: title,
          actionLabel: AppLocalizations.of(context).signOut,
          onAction: () => Navigator.of(context).pop(true),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: TroskySpacing.s20),
              child: Text(
                body,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _signOut(List<DeviceSessionResponse> sessions) async {
    final l10n = AppLocalizations.of(context);
    final one = sessions.length == 1;
    final sure = await _confirm(
      one
          ? l10n.devicesSignOutOneTitle(_name(l10n, sessions.single))
          : l10n.devicesSignOutOthersTitle,
      one ? l10n.devicesSignOutOneBody : l10n.devicesSignOutOthersBody,
    );
    if (!sure || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(deviceSessionRepositoryProvider);
    final telemetry = ref.read(telemetryProvider);
    setState(() => _busy.addAll(sessions.map((s) => s.id)));
    AppFailure? failure;
    var done = 0;
    for (final session in sessions) {
      switch (await repository.revoke(session.id)) {
        // Already gone counts as signed out.
        case Ok() || Err(failure: NotFoundFailure()):
          done++;
        case Err(failure: final f):
          failure ??= f;
      }
    }
    telemetry.emit(
      TelemetryEvent('fleet_devices_signed_out', {
        'count': done,
        'all': !one,
        'failed': failure != null,
      }),
    );
    if (!mounted) return;
    setState(() => _busy.removeAll(sessions.map((s) => s.id)));
    ref.invalidate(deviceSessionsProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? l10n.devicesSignedOut(done)
              : failureCopy(l10n, failure),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(deviceSessionsProvider);
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.securityTitle,
            trailing: FleetTextButton(
              label: l10n.passwordChange,
              onPressed: () => showChangePasswordDialog(context),
            ),
          ),
          Text(
            l10n.devicesTitle,
            style: TroskyTypography.body13SemiBold.copyWith(
              color: TroskyColors.ink,
            ),
          ),
          switch (sessions) {
            AsyncData(:final value) => _list(l10n, value),
            AsyncError(:final error) => FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () {
                ref
                    .read(telemetryProvider)
                    .emit(TelemetryEvent('fleet_retry', {'screen': 'devices'}));
                ref.invalidate(deviceSessionsProvider);
              },
            ),
            _ => const FleetLoadingRows(rows: 2),
          },
        ],
      ),
    );
  }

  Widget _list(AppLocalizations l10n, List<DeviceSessionResponse> sessions) {
    final others = [
      for (final s in sessions)
        if (!s.isCurrent) s,
    ];
    final shown = _all ? sessions : sessions.take(SecurityCard.shortList);
    final now = ref.watch(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final session in shown)
          _Session(
            name: _name(l10n, session),
            detail: session.isCurrent
                ? l10n.devicesActive
                : l10n.devicesLast(when(l10n, session.lastSeenAt, now: now)),
            current: session.isCurrent,
            onSignOut: _busy.contains(session.id)
                ? null
                : () => _signOut([session]),
          ),
        if (shown.length < sessions.length || others.length > 1)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              if (others.length > 1)
                FleetTextButton(
                  label: l10n.devicesSignOutOthers,
                  color: TroskyColors.redDark,
                  onPressed: _busy.isEmpty ? () => _signOut(others) : null,
                ),
              if (shown.length < sessions.length)
                FleetTextButton(
                  label: l10n.devicesShowAll(sessions.length),
                  onPressed: () => setState(() => _all = true),
                ),
            ],
          ),
      ],
    );
  }
}

String _name(AppLocalizations l10n, DeviceSessionResponse session) {
  final name = session.deviceName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return (session.userAgent ?? '').contains('Mozilla')
      ? l10n.devicesBrowser
      : l10n.devicesUnknown;
}

class _Session extends StatelessWidget {
  const _Session({
    required this.name,
    required this.detail,
    required this.current,
    required this.onSignOut,
  });

  final String name;
  final String detail;
  final bool current;

  /// Null while it is being signed out.
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: TroskyColors.dividerSubtle)),
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [FleetCell(name), FleetCell(detail, muted: true)],
              ),
            ),
          ),
          if (current)
            FleetStatusChip(label: l10n.devicesThis, tone: TroskyTagTone.green)
          else
            Semantics(
              label: l10n.devicesSignOutLabel(name),
              excludeSemantics: true,
              button: true,
              enabled: onSignOut != null,
              onTap: onSignOut,
              child: FleetTextButton(
                label: l10n.signOut,
                color: TroskyColors.redDark,
                onPressed: onSignOut,
              ),
            ),
        ],
      ),
    );
  }
}
