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
  policeReport(DocumentType.policeReport, required: false, sides: ['page']);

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

  /// The photos it takes, each sent as its own upload (front and back
  /// until the backend takes a side: gap G44). Also the file name stem.
  final List<String> sides;

  /// The driver types the date it expires; the admin confirms it.
  final bool needsExpiry;

  /// A live photo from the front camera, never the gallery.
  final bool selfie;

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
  // The app names each side `<kind>-<side>.<ext>` (until G44 adds a side
  // field): the newest of each side is the paper as it stands. Uploads not
  // named that way (made elsewhere) count as the newest ones.
  final bySide = [
    for (final side in kind.sides)
      ?mine
          .where((d) => d.originalFilename.startsWith('${kind.slug}-$side.'))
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
