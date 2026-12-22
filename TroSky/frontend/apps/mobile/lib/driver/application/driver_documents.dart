import 'package:trosky_api/trosky_api.dart';

/// One kind of paper a driver sends for review (D-02, decision 45), and
/// how it is photographed.
enum DriverDocumentKind {
  licence(
    DocumentType.driverLicense,
    required: true,
    sides: ['front', 'back'],
    needsExpiry: true,
  ),
  ghanaCard(
    DocumentType.ghanaCard,
    required: true,
    sides: ['front', 'back'],
    needsExpiry: true,
  ),
  photo(
    DocumentType.profilePhoto,
    required: true,
    sides: ['photo'],
    selfie: true,
  ),
  policeReport(DocumentType.policeReport, required: false, sides: ['page']),

  /// Not needed to be approved, but a driver whose insurance runs out is
  /// blocked until a renewal is confirmed.
  insurance(
    DocumentType.vehicleInsurance,
    required: false,
    sides: ['page'],
    needsExpiry: true,
  );

  const DriverDocumentKind(
    this.type, {
    required this.required,
    required this.sides,
    this.needsExpiry = false,
    this.selfie = false,
  });

  final DocumentType type;

  /// An admin won't approve the driver without it.
  final bool required;

  /// The photos it takes, each sent as its own upload. Also the file name
  /// stem.
  final List<String> sides;

  /// The driver types the date it expires; the admin confirms it.
  final bool needsExpiry;

  /// A live photo from the front camera, never the gallery.
  final bool selfie;

  /// The side the server is told [side]'s photo shows; null for a paper
  /// with one photo.
  DocumentSide? wireSide(String side) => switch (side) {
    'front' => DocumentSide.front,
    'back' => DocumentSide.back,
    _ => null,
  };

  /// The route's `:kind` value.
  String get slug => name;

  static DriverDocumentKind? fromSlug(String? slug) {
    for (final kind in values) {
      if (kind.slug == slug) return kind;
    }
    return null;
  }
}

/// Where one kind of paper stands.
enum DriverDocumentState { missing, pending, approved, rejected, expired }

/// [state] of a [DriverDocumentKind], with the admin's reason when it was
/// sent back.
class DriverDocumentStanding {
  const DriverDocumentStanding(this.state, {this.rejectionReason});
  final DriverDocumentState state;
  final String? rejectionReason;
}

/// Where [kind] stands from the driver's documents: its latest upload of
/// each side. Any side sent back or expired counts for the whole document;
/// it is approved only when every side of that upload is.
DriverDocumentStanding standingOf(
  DriverDocumentKind kind,
  List<VehicleDocumentResponse> documents,
) {
  final mine = documents.where((d) => d.documentType == kind.type).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  if (mine.isEmpty) {
    return const DriverDocumentStanding(DriverDocumentState.missing);
  }
  // The newest photo of each side is the paper as it stands. An upload
  // without a side was made before the server took one: the app named it
  // `<kind>-<side>.<ext>`. Others count as the newest ones.
  final bySide = [
    for (final side in kind.sides)
      ?mine
          .where(
            (d) => d.side != null
                ? d.side == kind.wireSide(side)
                : d.originalFilename.startsWith('${kind.slug}-$side.'),
          )
          .firstOrNull,
  ];
  final byName = bySide.isNotEmpty && kind.sides.length > 1;
  final latest = byName ? bySide : mine.take(kind.sides.length).toList();
  for (final doc in latest) {
    if (doc.status == DocumentStatus.rejected) {
      return DriverDocumentStanding(
        DriverDocumentState.rejected,
        rejectionReason: doc.rejectionReason,
      );
    }
  }
  if (latest.any((d) => d.status == DocumentStatus.expired)) {
    return const DriverDocumentStanding(DriverDocumentState.expired);
  }
  // The server checks the sides apart once it was told which is which: one
  // that never arrived is still to be sent.
  if (byName &&
      latest.length < kind.sides.length &&
      latest.any((d) => d.side != null)) {
    return const DriverDocumentStanding(DriverDocumentState.missing);
  }
  // A single approved PDF of both sides (an older upload) counts too.
  if ((!byName || latest.length == kind.sides.length) &&
      latest.every((d) => d.status == DocumentStatus.approved)) {
    return const DriverDocumentStanding(DriverDocumentState.approved);
  }
  return const DriverDocumentStanding(DriverDocumentState.pending);
}

/// How many required papers are approved, out of how many.
(int, int) requiredApproved(List<VehicleDocumentResponse> documents) {
  final required = DriverDocumentKind.values.where((k) => k.required);
  return (
    required
        .where(
          (k) => standingOf(k, documents).state == DriverDocumentState.approved,
        )
        .length,
    required.length,
  );
}

/// A required paper the driver still has to send, or send again.
bool needsAction(List<VehicleDocumentResponse> documents) =>
    DriverDocumentKind.values.where((k) => k.required).any((k) {
      final state = standingOf(k, documents).state;
      return state == DriverDocumentState.missing ||
          state == DriverDocumentState.rejected ||
          state == DriverDocumentState.expired;
    });

/// How long before a paper expires Home starts to remind the driver.
const int paperReminderDays = 30;

enum DriverPaperNoticeReason { sentBack, expiresSoon, expired, renewBy }

/// The one thing about their papers a working driver should do next.
class DriverPaperNotice {
  const DriverPaperNotice(this.kind, this.reason, {this.expiry, this.renewBy});

  final DriverDocumentKind kind;
  final DriverPaperNoticeReason reason;
  final DateTime? expiry;
  final DateTime? renewBy;
}

/// The most pressing notice for an approved driver, or null. In order:
/// expired insurance (it ends in a block), a paper sent back, a paper
/// expired, then the paper that expires next. A paper already uploaded
/// again and waiting for review asks for nothing.
DriverPaperNotice? paperNotice({
  required List<VehicleDocumentResponse> documents,
  required DateTime licenceExpiry,
  required InsuranceStandingResponse? insurance,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final standings = {
    for (final kind in DriverDocumentKind.values)
      kind: standingOf(kind, documents).state,
  };
  bool inReview(DriverDocumentKind kind) =>
      standings[kind] == DriverDocumentState.pending;

  if (insurance != null &&
      insurance.status == InsuranceStatus.expired &&
      !inReview(DriverDocumentKind.insurance)) {
    return DriverPaperNotice(
      DriverDocumentKind.insurance,
      DriverPaperNoticeReason.renewBy,
      expiry: insurance.expiryDate,
      renewBy: insurance.renewBy,
    );
  }
  for (final kind in DriverDocumentKind.values) {
    if (standings[kind] == DriverDocumentState.rejected) {
      return DriverPaperNotice(kind, DriverPaperNoticeReason.sentBack);
    }
  }

  /// When the approved [kind] runs out, by the date an admin confirmed.
  DateTime? confirmed(DriverDocumentKind kind) {
    DateTime? latest;
    for (final doc in documents) {
      final expiry = doc.expiryDate;
      if (doc.documentType != kind.type || expiry == null) continue;
      if (doc.status != DocumentStatus.approved &&
          doc.status != DocumentStatus.expired) {
        continue;
      }
      if (latest == null || expiry.isAfter(latest)) latest = expiry;
    }
    return latest;
  }

  final expiries = <(DriverDocumentKind, DateTime)>[
    (
      DriverDocumentKind.licence,
      confirmed(DriverDocumentKind.licence) ?? licenceExpiry,
    ),
    if (confirmed(DriverDocumentKind.ghanaCard) case final expiry?)
      (DriverDocumentKind.ghanaCard, expiry),
    if (insurance case InsuranceStandingResponse(
      status: InsuranceStatus.valid,
      :final expiryDate?,
    ))
      (DriverDocumentKind.insurance, expiryDate),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  for (final (kind, expiry) in expiries) {
    if (inReview(kind)) continue;
    // Dates without a time: the paper is good through that day.
    final day = DateTime(expiry.year, expiry.month, expiry.day);
    if (day.isBefore(today)) {
      return DriverPaperNotice(
        kind,
        DriverPaperNoticeReason.expired,
        expiry: day,
      );
    }
    if (!day.isAfter(
      DateTime(today.year, today.month, today.day + paperReminderDays),
    )) {
      return DriverPaperNotice(
        kind,
        DriverPaperNoticeReason.expiresSoon,
        expiry: day,
      );
    }
  }
  return null;
}
