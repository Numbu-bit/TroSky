// P-21d Devices & sessions (derived from Trusted contacts, P-21c): the
// phones and browsers signed in to this account, from `GET /auth/sessions`.
// Another device can be signed out (`DELETE /auth/sessions/{id}`), one at a
// time or all at once, so a lost or shared phone loses access (audit 04,
// P1 #18). This phone signs out from Profile's own Sign out.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/offline_banner.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/identity_providers.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  /// Sessions being signed out, so their buttons wait.
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('devices_opened'));
    });
  }

  Future<bool> _confirm({required String title, required String body}) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s20,
            TroskySpacing.s8,
            TroskySpacing.s20,
            TroskySpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: TroskyTypography.heading22ExtraBold),
              const SizedBox(height: TroskySpacing.s8),
              Text(body, style: TroskyTypography.body14Regular),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                key: const Key('devicesConfirm'),
                label: l10n.devicesSignOut,
                variant: TroskyButtonVariant.danger,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
              const SizedBox(height: TroskySpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(false),
                child: Text(l10n.trustedContactsCancel),
              ),
            ],
          ),
        ),
      ),
    );
    return confirmed == true && mounted;
  }

  /// Signs [sessions] out; says how it went. Never this phone's session.
  Future<void> _revoke(List<DeviceSessionResponse> sessions) async {
    final others = [
      for (final s in sessions)
        if (!s.isCurrent) s,
    ];
    if (others.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.addAll(others.map((s) => s.id)));
    final repo = ref.read(deviceSessionRepositoryProvider);
    AppFailure? failure;
    var done = 0;
    for (final s in others) {
      final result = await repo.revoke(s.id);
      switch (result) {
        case Ok():
          done++;
        // Already gone counts as signed out.
        case Err(failure: NotFoundFailure()):
          done++;
        case Err(failure: final f):
          failure ??= f;
      }
    }
    if (!mounted) return;
    setState(() => _busy.removeAll(others.map((s) => s.id)));
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('devices_signed_out', {
            'count': done,
            'all': others.length > 1,
            'failed': failure != null,
          }),
        );
    ref.invalidate(deviceSessionsProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? l10n.devicesSignedOut(done)
              : failureMessage(context, failure),
        ),
      ),
    );
  }

  Future<void> _signOutOne(DeviceSessionResponse session) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      title: l10n.devicesSignOutOneTitle(_deviceLabel(l10n, session)),
      body: l10n.devicesSignOutOneBody,
    );
    if (ok) await _revoke([session]);
  }

  Future<void> _signOutOthers(List<DeviceSessionResponse> sessions) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      title: l10n.devicesSignOutOthersTitle,
      body: l10n.devicesSignOutOthersBody,
    );
    if (ok) await _revoke(sessions);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(deviceSessionsProvider);
    final Widget body = switch (async.value) {
      null when async.isLoading => const Center(
        child: CircularProgressIndicator(),
      ),
      Ok(:final value) => RefreshIndicator(
        color: TroskyColors.green,
        onRefresh: () async {
          ref.invalidate(deviceSessionsProvider);
          await ref.read(deviceSessionsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(TroskySpacing.s14),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TroskySpacing.s4,
                0,
                TroskySpacing.s4,
                TroskySpacing.s12,
              ),
              child: Text(
                l10n.devicesIntro,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: TroskyColors.surface,
                borderRadius: BorderRadius.circular(TroskyRadii.r18),
                boxShadow: TroskyShadows.card,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (index, session) in value.indexed)
                    _SessionRow(
                      session: session,
                      divided: index > 0,
                      busy: _busy.contains(session.id),
                      onSignOut: () => _signOutOne(session),
                    ),
                ],
              ),
            ),
            if (value.where((s) => !s.isCurrent).length > 1) ...[
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                key: const Key('devicesSignOutOthers'),
                label: l10n.devicesSignOutOthers,
                variant: TroskyButtonVariant.outline,
                onPressed: _busy.isEmpty ? () => _signOutOthers(value) : null,
              ),
            ],
          ],
        ),
      ),
      _ => Center(
        child: Padding(
          padding: const EdgeInsets.all(TroskySpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.devicesLoadFailed,
                textAlign: TextAlign.center,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s12),
              TextButton(
                onPressed: () => ref.invalidate(deviceSessionsProvider),
                child: Text(l10n.ghanaCardRetry),
              ),
            ],
          ),
        ),
      ),
    };
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(
          title: Text(l10n.devicesTitle),
          backgroundColor: TroskyColors.surface,
          foregroundColor: TroskyColors.ink,
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SessionOfflineBanner(),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Android phone", "iPhone 12", or "Unknown device".
String _deviceLabel(AppLocalizations l10n, DeviceSessionResponse s) {
  final name = s.deviceName?.trim();
  if (name != null && name.isNotEmpty) return name;
  final ua = s.userAgent ?? '';
  if (ua.contains('Android')) return l10n.devicesAndroid;
  if (ua.contains('iPhone') || ua.contains('iOS')) return l10n.devicesIphone;
  if (ua.contains('Mozilla')) return l10n.devicesBrowser;
  return l10n.devicesUnknown;
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.divided,
    required this.busy,
    required this.onSignOut,
  });

  final DeviceSessionResponse session;
  final bool divided;
  final bool busy;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = _deviceLabel(l10n, session);
    final lastSeen = DateFormat(
      'd MMM y, HH:mm',
    ).format(session.lastSeenAt.toLocal());
    final detail = session.isCurrent
        ? l10n.devicesActiveNow
        : l10n.devicesLastActive(lastSeen);
    final web = label == l10n.devicesBrowser;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? const Border(top: BorderSide(color: TroskyColors.border))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s14,
          TroskySpacing.s10,
          TroskySpacing.s4,
          TroskySpacing.s10,
        ),
        child: Row(
          children: [
            Icon(
              web ? Icons.computer_outlined : Icons.smartphone_outlined,
              size: 22,
              color: TroskyColors.navySlate,
            ),
            const SizedBox(width: TroskySpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TroskyTypography.body14SemiBold.copyWith(
                            color: TroskyColors.textPrimary,
                          ),
                        ),
                      ),
                      if (session.isCurrent) ...[
                        const SizedBox(width: TroskySpacing.s6),
                        TroskyStatusChip(
                          label: l10n.devicesThisPhone,
                          tone: TroskyTagTone.green,
                        ),
                      ],
                    ],
                  ),
                  // Two lines: the date and time must stay readable on a
                  // narrow phone and at large text (it was cut off at 1 line).
                  Text(
                    detail,
                    key: ValueKey('devicesDetail-${session.id}'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (!session.isCurrent)
              busy
                  ? const Padding(
                      padding: EdgeInsets.all(TroskySpacing.s14),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : TextButton(
                      key: ValueKey('devicesSignOut-${session.id}'),
                      onPressed: onSignOut,
                      style: TextButton.styleFrom(
                        foregroundColor: TroskyColors.red,
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(
                        l10n.devicesSignOut,
                        semanticsLabel: l10n.devicesSignOutSemantics(label),
                      ),
                    )
            else
              const SizedBox(width: TroskySpacing.s10),
          ],
        ),
      ),
    );
  }
}
