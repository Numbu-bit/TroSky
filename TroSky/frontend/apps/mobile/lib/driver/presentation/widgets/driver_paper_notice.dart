import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../application/driver_documents.dart';
import '../../application/driver_providers.dart';
import '../driver_documents_screen.dart' show documentKindTitle;

/// Home's reminder about the driver's papers (decision 68): one that was
/// sent back, has expired or expires within [paperReminderDays] days, with
/// the way to upload it. Nothing when all is well. The card is D8's amber
/// note.
class DriverPaperNoticeCard extends ConsumerWidget {
  const DriverPaperNoticeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(driverPaperNoticeProvider);
    if (notice == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final paper = documentKindTitle(l10n, notice.kind);
    String day(DateTime? date) =>
        date == null ? '–' : DateFormat.yMMMd().format(date);
    final text = switch (notice.reason) {
      DriverPaperNoticeReason.renewBy => l10n.driverInsuranceRenewBy(
        day(notice.expiry),
        day(notice.renewBy),
      ),
      DriverPaperNoticeReason.sentBack => l10n.driverPaperSentBack(paper),
      DriverPaperNoticeReason.expired => l10n.driverPaperExpired(
        paper,
        day(notice.expiry),
      ),
      DriverPaperNoticeReason.expiresSoon => l10n.driverPaperExpires(
        paper,
        day(notice.expiry),
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s14),
      child: Container(
        key: const Key('driverPaperNotice'),
        padding: const EdgeInsets.only(
          left: TroskySpacing.s14,
          right: TroskySpacing.s4,
        ),
        decoration: BoxDecoration(
          color: TroskyColors.amberA10,
          borderRadius: BorderRadius.circular(TroskyRadii.r14),
          border: Border.all(color: TroskyColors.amberA30),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: TroskySpacing.s12,
                ),
                child: Text(
                  text,
                  style: TroskyTypography.body13SemiBold.copyWith(
                    color: TroskyColors.amberTextDeep,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                ref
                    .read(telemetryProvider)
                    .emit(
                      TelemetryEvent('driver_paper_notice_tapped', {
                        'kind': notice.kind.slug,
                        'reason': notice.reason.name,
                      }),
                    );
                // A paper sent back: the list has the reason.
                if (notice.reason == DriverPaperNoticeReason.sentBack) {
                  context.pushNamed(AppRoute.driverDocuments.name);
                } else {
                  context.pushNamed(
                    AppRoute.driverDocumentUpload.name,
                    pathParameters: {'kind': notice.kind.slug},
                  );
                }
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: TroskyColors.amberTextDeep,
              ),
              child: Text(l10n.driverPaperUpload),
            ),
          ],
        ),
      ),
    );
  }
}
