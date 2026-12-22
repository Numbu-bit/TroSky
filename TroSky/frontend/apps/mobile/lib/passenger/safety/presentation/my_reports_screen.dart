// My reports (derived): what the passenger reported, where it stands and
// what TroSky support wrote back.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/app_language.dart';
import '../../../app/offline_banner.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/reports_providers.dart';

class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('my_reports_opened'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(myReportsProvider);
    return _Page(
      title: l10n.myReportsTitle,
      onRefresh: () => ref.refresh(myReportsProvider.future),
      child: switch (page) {
        AsyncValue(value: final page?) when page.reports.isEmpty => _Message(
          title: l10n.myReportsEmptyTitle,
          body: l10n.myReportsEmptyBody,
        ),
        AsyncValue(value: final page?) => _list(l10n, page),
        AsyncValue(:final error?) => _LoadError(
          error: error,
          onRetry: () => ref.invalidate(myReportsProvider),
        ),
        _ => const _Loading(),
      },
    );
  }

  Widget _list(AppLocalizations l10n, ReportsPage page) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(TroskySpacing.s14),
    children: [
      Container(
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r18),
          boxShadow: TroskyShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, report) in page.reports.indexed)
              _ReportRow(report: report, divided: index > 0),
          ],
        ),
      ),
      if (page.hasMore) ...[
        const SizedBox(height: TroskySpacing.s12),
        if (page.loadMoreFailed) ...[
          Text(
            l10n.myReportsMoreError,
            textAlign: TextAlign.center,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s8),
        ],
        TroskyButton(
          label: l10n.myReportsMore,
          variant: TroskyButtonVariant.outline,
          onPressed: page.loadingMore
              ? null
              : () => ref.read(myReportsProvider.notifier).loadMore(),
        ),
      ],
    ],
  );
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report, required this.divided});

  final ComplaintResponse report;
  final bool divided;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? Border(top: BorderSide(color: TroskyColors.border))
            : null,
      ),
      child: InkWell(
        onTap: () => context.pushNamed(
          AppRoute.reportDetails.name,
          pathParameters: {'reportId': report.id},
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s14,
            vertical: TroskySpacing.s12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.body14SemiBold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s2),
                    Text(
                      _date(l10n, report.createdAt),
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: TroskySpacing.s8),
              _StatusChip(status: report.status),
              Icon(Icons.chevron_right, size: 18, color: TroskyColors.chevron),
            ],
          ),
        ),
      ),
    );
  }
}

/// One report: what was said, the messages both ways, oldest first, and a
/// box to write back.
class ReportDetailsScreen extends ConsumerWidget {
  const ReportDetailsScreen({super.key, required this.reportId});

  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = reportDetailsProvider(reportId);
    final details = ref.watch(provider);
    return _Page(
      title: l10n.reportDetailsTitle,
      onRefresh: () => ref.refresh(provider.future),
      child: switch (details) {
        AsyncValue(value: final details?) => _details(l10n, details),
        AsyncValue(:final error?) => _LoadError(
          error: error,
          onRetry: () => ref.invalidate(provider),
        ),
        _ => const _Loading(),
      },
    );
  }

  Widget _details(AppLocalizations l10n, ReportDetails details) {
    final report = details.report;
    final messages = details.messages;
    final closed =
        report.status == ComplaintStatus.resolved ||
        report.status == ComplaintStatus.dismissed;
    final notes = report.resolutionNotes?.trim() ?? '';
    Widget text(String value) => Text(
      value,
      style: TroskyTypography.body14Regular.copyWith(
        color: TroskyColors.textPrimary,
      ),
    );
    Widget note(String value) => Text(
      value,
      style: TroskyTypography.body13Regular.copyWith(
        color: TroskyColors.textSecondary,
      ),
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(TroskySpacing.s14),
      children: [
        TroskyDetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusChip(status: report.status),
              const SizedBox(height: TroskySpacing.s10),
              Text(
                report.subject,
                style: TroskyTypography.heading15Bold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s2),
              note(_date(l10n, report.createdAt)),
              const SizedBox(height: TroskySpacing.s12),
              text(report.description),
            ],
          ),
        ),
        const SizedBox(height: TroskySpacing.s14),
        TroskyDetailsCard(
          label: l10n.reportDetailsReplies,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (messages == null)
                note(l10n.reportDetailsRepliesError)
              else if (messages.isEmpty && notes.isEmpty)
                note(
                  closed
                      ? l10n.reportDetailsClosedNoReply
                      : l10n.reportDetailsNoReplies,
                ),
              for (final message
                  in messages ?? const <ComplaintMessageResponse>[])
                Padding(
                  padding: const EdgeInsets.only(bottom: TroskySpacing.s14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.fromSupport
                            ? l10n.reportReplySupport
                            : l10n.reportReplyYou,
                        style: TroskyTypography.body12SemiBold.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s2),
                      text(message.body),
                      const SizedBox(height: TroskySpacing.s2),
                      note(_date(l10n, message.createdAt)),
                    ],
                  ),
                ),
              if (notes.isNotEmpty) text(notes),
            ],
          ),
        ),
        const SizedBox(height: TroskySpacing.s14),
        if (report.status == ComplaintStatus.dismissed)
          note(l10n.reportReplyClosed)
        else
          _ReplyBox(report: report),
      ],
    );
  }
}

/// Writes back to support (`POST /complaints/{id}/messages`). What was
/// typed stays until it is sent.
class _ReplyBox extends ConsumerStatefulWidget {
  const _ReplyBox({required this.report});

  final ComplaintResponse report;

  @override
  ConsumerState<_ReplyBox> createState() => _ReplyBoxState();
}

class _ReplyBoxState extends ConsumerState<_ReplyBox> {
  final _body = TextEditingController();
  bool _sending = false;
  bool _failed = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _body.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _failed = false;
    });
    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(safetyRepositoryProvider)
        .replyToComplaint(widget.report.id, body);
    telemetry.emit(switch (result) {
      Ok() => TelemetryEvent('report_reply_sent'),
      Err(:final failure) => TelemetryEvent('report_reply_failed', {
        'reason': failure.code,
      }),
    });
    if (!mounted) return;
    final closed =
        result is Err<ComplaintMessageResponse> &&
        result.failure.code == 'COMPLAINT_CLOSED';
    setState(() {
      _sending = false;
      _failed = result is Err && !closed;
    });
    if (result is Err && !closed) return;
    if (!closed) _body.clear();
    // Sent, or closed by support meanwhile: show the report as it is now.
    ref.invalidate(reportDetailsProvider(widget.report.id));
    ref.invalidate(myReportsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.reportReplyLabel,
          style: TroskyTypography.body14SemiBold.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        if (widget.report.status == ComplaintStatus.resolved) ...[
          const SizedBox(height: TroskySpacing.s2),
          Text(
            l10n.reportReplyReopens,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: TroskySpacing.s8),
        TextField(
          controller: _body,
          enabled: !_sending,
          minLines: 2,
          maxLines: 6,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: l10n.reportReplyHint),
          onChanged: (_) => setState(() {}),
        ),
        if (_failed) ...[
          const SizedBox(height: TroskySpacing.s8),
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.reportReplyFailed,
              style: TroskyTypography.body14Regular.copyWith(
                color: TroskyColors.textRed,
              ),
            ),
          ),
        ],
        const SizedBox(height: TroskySpacing.s12),
        TroskyButton(
          label: l10n.reportReplySend,
          variant: TroskyButtonVariant.primary,
          onPressed: _body.text.trim().isEmpty || _sending ? null : _send,
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, tone) = switch (status) {
      ComplaintStatus.open => (l10n.reportStatusOpen, TroskyTagTone.amber),
      ComplaintStatus.inReview => (
        l10n.reportStatusInReview,
        TroskyTagTone.amber,
      ),
      ComplaintStatus.resolved => (
        l10n.reportStatusResolved,
        TroskyTagTone.green,
      ),
      ComplaintStatus.dismissed => (
        l10n.reportStatusClosed,
        TroskyTagTone.gray,
      ),
    };
    return TroskyStatusChip(label: label, tone: tone);
  }
}

String _date(AppLocalizations l10n, DateTime at) =>
    DateFormat('d MMM y, HH:mm', dateLocale(l10n)).format(at.toLocal());

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.onRefresh,
    required this.child,
  });

  final String title;
  final Future<Object?> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: TroskySystemUi.darkIcons,
    child: Scaffold(
      backgroundColor: TroskyColors.background,
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            const SessionOfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: () =>
                    onRefresh().then((_) {}, onError: (Object _) {}),
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(TroskySpacing.s14),
    children: const [
      TroskySkeleton(
        width: double.infinity,
        height: 150,
        radius: TroskyRadii.r18,
      ),
    ],
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.symmetric(
      horizontal: TroskySpacing.s24,
      vertical: TroskySpacing.s32,
    ),
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: TroskyTypography.heading15Bold.copyWith(
          color: TroskyColors.textPrimary,
        ),
      ),
      const SizedBox(height: TroskySpacing.s6),
      Text(
        body,
        textAlign: TextAlign.center,
        style: TroskyTypography.body13Regular.copyWith(
          color: TroskyColors.textSecondary,
        ),
      ),
      if (action != null) ...[
        const SizedBox(height: TroskySpacing.s16),
        action!,
      ],
    ],
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = this.error;
    return _Message(
      title: l10n.myReportsLoadError,
      body: error is AppFailure ? failureMessage(context, error) : '',
      action: TroskyButton(
        label: l10n.offlineRetry,
        variant: TroskyButtonVariant.outline,
        onPressed: onRetry,
      ),
    );
  }
}
