import 'package:flutter/widgets.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';

/// A status as A:Fleet's `StatusChip`, on the AA-safe white chip with the
/// status colour as a dot (decision 30).
class FleetStatusChip extends StatelessWidget {
  const FleetStatusChip({super.key, required this.label, required this.tone});

  FleetStatusChip.approval(
    AppLocalizations l10n,
    ApprovalStatus status, {
    Key? key,
  }) : this(
         key: key,
         label: approvalLabel(l10n, status),
         tone: approvalTone(status),
       );

  FleetStatusChip.document(
    AppLocalizations l10n,
    DocumentStatus status, {
    Key? key,
  }) : this(
         key: key,
         label: documentStatusLabel(l10n, status),
         tone: switch (status) {
           DocumentStatus.approved => TroskyTagTone.green,
           DocumentStatus.rejected ||
           DocumentStatus.expired => TroskyTagTone.red,
           DocumentStatus.pending ||
           DocumentStatus.underReview => TroskyTagTone.amber,
         },
       );

  FleetStatusChip.trip(
    AppLocalizations l10n,
    TripStatus status, {
    required bool stale,
    Key? key,
  }) : this(
         key: key,
         label: stale ? l10n.tripNoSignal : tripStatusLabel(l10n, status),
         tone: stale
             ? TroskyTagTone.gray
             : switch (status) {
                 TripStatus.inProgress => TroskyTagTone.green,
                 TripStatus.boarding ||
                 TripStatus.paused => TroskyTagTone.amber,
                 TripStatus.cancelled => TroskyTagTone.red,
                 TripStatus.scheduled ||
                 TripStatus.completed => TroskyTagTone.gray,
               },
       );

  final String label;
  final TroskyTagTone tone;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: TroskyColors.border),
      borderRadius: BorderRadius.circular(TroskyRadii.full),
    ),
    child: TroskyStatusChip(label: label, tone: tone),
  );
}

TroskyTagTone approvalTone(ApprovalStatus status) => switch (status) {
  ApprovalStatus.approved => TroskyTagTone.green,
  ApprovalStatus.pending || ApprovalStatus.underReview => TroskyTagTone.amber,
  ApprovalStatus.rejected ||
  ApprovalStatus.suspended ||
  ApprovalStatus.expired => TroskyTagTone.red,
};

String approvalLabel(AppLocalizations l10n, ApprovalStatus status) =>
    switch (status) {
      ApprovalStatus.pending => l10n.statusPending,
      ApprovalStatus.underReview => l10n.statusUnderReview,
      ApprovalStatus.approved => l10n.statusApproved,
      ApprovalStatus.rejected => l10n.statusRejected,
      ApprovalStatus.suspended => l10n.statusSuspended,
      ApprovalStatus.expired => l10n.statusExpired,
    };

String documentStatusLabel(AppLocalizations l10n, DocumentStatus status) =>
    switch (status) {
      DocumentStatus.pending => l10n.statusPending,
      DocumentStatus.underReview => l10n.statusUnderReview,
      DocumentStatus.approved => l10n.statusApproved,
      DocumentStatus.rejected => l10n.statusRejected,
      DocumentStatus.expired => l10n.statusExpired,
    };

String tripStatusLabel(AppLocalizations l10n, TripStatus status) =>
    switch (status) {
      TripStatus.scheduled => l10n.tripScheduled,
      TripStatus.boarding => l10n.tripBoarding,
      TripStatus.inProgress => l10n.tripOnTheRoad,
      TripStatus.paused => l10n.tripPaused,
      TripStatus.completed => l10n.tripCompleted,
      TripStatus.cancelled => l10n.tripCancelled,
    };

String vehicleTypeLabel(AppLocalizations l10n, VehicleType type) =>
    switch (type) {
      VehicleType.bus => l10n.vehicleTypeBus,
      VehicleType.minibus => l10n.vehicleTypeMinibus,
      VehicleType.shuttle => l10n.vehicleTypeShuttle,
      VehicleType.sedan => l10n.vehicleTypeSedan,
      VehicleType.other => l10n.vehicleTypeOther,
    };

String documentTypeLabel(AppLocalizations l10n, DocumentType type) =>
    switch (type) {
      DocumentType.vehicleInsurance => l10n.docInsurance,
      DocumentType.vehicleRegistration => l10n.docRegistration,
      DocumentType.roadworthinessCertificate => l10n.docRoadworthy,
      DocumentType.driverLicense => l10n.docDriverLicense,
      DocumentType.profilePhoto => l10n.docProfilePhoto,
      DocumentType.ghanaCard => l10n.docGhanaCard,
      DocumentType.policeReport => l10n.docPoliceReport,
      DocumentType.other => l10n.docOther,
    };

String seatTypeLabel(AppLocalizations l10n, SeatType type) => switch (type) {
  SeatType.standard => l10n.seatStandard,
  SeatType.window => l10n.seatWindow,
  SeatType.aisle => l10n.seatAisle,
  SeatType.vip => l10n.seatVip,
};
