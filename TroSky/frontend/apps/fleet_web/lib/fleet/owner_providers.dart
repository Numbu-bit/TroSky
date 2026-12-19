import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';

import '../common/format.dart';

import '../app/providers.dart';
import 'fleet_providers.dart';

part 'owner_providers.g.dart';

/// One fleet with its totals (`GET /fleets/{id}/analytics`) and its
/// revenue in pesewas.
typedef FleetTotals = ({
  FleetResponse fleet,
  FleetSummaryResponse summary,
  int revenue,
});

/// Every fleet of the owner with its totals, for V4 Earnings and V7
/// Account. Fetched together: an owner has a handful of fleets.
@Riverpod(retry: noRetry)
Future<List<FleetTotals>> ownerTotals(Ref ref) async {
  final fleets = await ref.watch(fleetsProvider.future);
  final summaries = await Future.wait([
    for (final fleet in fleets)
      ref.watch(fleetSummaryProvider(fleet.id).future),
  ]);
  return [
    for (final (i, fleet) in fleets.indexed)
      (
        fleet: fleet,
        summary: summaries[i],
        // A total that doesn't parse shows the error state, never ₵0.
        revenue:
            pesewas(summaries[i].totalRevenue) ??
            (throw FormatException(
              'total_revenue is not a decimal',
              summaries[i].totalRevenue,
            )),
      ),
  ];
}

/// The three vehicle papers the console asks for on each vehicle (F-06):
/// TroSky checks them before the vehicle carries passengers.
const requiredVehicleDocuments = [
  DocumentType.vehicleRegistration,
  DocumentType.vehicleInsurance,
  DocumentType.roadworthinessCertificate,
];

/// How soon an expiry date counts as "expires soon".
const expiresSoonWithin = Duration(days: 60);

/// How urgent an alert is: [high] stops the vehicle (missing, expired,
/// rejected), [medium] needs the owner soon, [low] waits on TroSky.
enum AlertLevel { high, medium, low }

/// What needs attention on one vehicle.
sealed class FleetAlert {
  const FleetAlert(this.vehicle, this.level);

  final VehicleResponse vehicle;
  final AlertLevel level;
}

/// Required documents that were never uploaded.
final class MissingDocuments extends FleetAlert {
  const MissingDocuments(VehicleResponse vehicle, this.types)
    : super(vehicle, AlertLevel.high);

  final List<DocumentType> types;
}

/// A document that is expired, rejected, expires soon or waits for review.
final class DocumentAlert extends FleetAlert {
  const DocumentAlert(VehicleResponse vehicle, this.document, this.kind)
    : super(
        vehicle,
        kind == DocumentAlertKind.expired || kind == DocumentAlertKind.rejected
            ? AlertLevel.high
            : kind == DocumentAlertKind.expiresSoon
            ? AlertLevel.medium
            : AlertLevel.low,
      );

  final VehicleDocumentResponse document;
  final DocumentAlertKind kind;
}

enum DocumentAlertKind { expired, rejected, expiresSoon, inReview }

/// A vehicle whose papers didn't load: the other vehicles still show.
final class PapersUnavailable extends FleetAlert {
  const PapersUnavailable(VehicleResponse vehicle)
    : super(vehicle, AlertLevel.medium);
}

/// The alerts for [vehicle] with its [documents] on [today] (a date in
/// local time), the most urgent first. The newest upload of each type
/// counts: an old rejected copy that was replaced raises nothing.
List<FleetAlert> vehicleAlerts(
  VehicleResponse vehicle,
  List<VehicleDocumentResponse> documents,
  DateTime today,
) {
  final latest = <DocumentType, VehicleDocumentResponse>{};
  for (final doc in documents) {
    final seen = latest[doc.documentType];
    if (seen == null || doc.createdAt.isAfter(seen.createdAt)) {
      latest[doc.documentType] = doc;
    }
  }
  final day = DateTime(today.year, today.month, today.day);
  final alerts = <FleetAlert>[
    if (requiredVehicleDocuments.where((t) => !latest.containsKey(t)).toList()
        case final missing when missing.isNotEmpty)
      MissingDocuments(vehicle, missing),
  ];
  for (final doc in latest.values) {
    final expiry = doc.expiryDate;
    final expiryDay = expiry == null
        ? null
        : DateTime(expiry.year, expiry.month, expiry.day);
    final kind = switch (doc.status) {
      DocumentStatus.expired => DocumentAlertKind.expired,
      _ when expiryDay != null && expiryDay.isBefore(day) =>
        DocumentAlertKind.expired,
      DocumentStatus.rejected => DocumentAlertKind.rejected,
      _
          when expiryDay != null &&
              !expiryDay.isAfter(day.add(expiresSoonWithin)) =>
        DocumentAlertKind.expiresSoon,
      DocumentStatus.pending ||
      DocumentStatus.underReview => DocumentAlertKind.inReview,
      DocumentStatus.approved => null,
    };
    if (kind != null) alerts.add(DocumentAlert(vehicle, doc, kind));
  }
  return alerts..sort((a, b) => a.level.index.compareTo(b.level.index));
}

/// V6: what needs attention across [fleetId]'s vehicles, the most urgent
/// first. One documents call per vehicle, run together.
@Riverpod(retry: noRetry)
Future<List<FleetAlert>> fleetAlerts(Ref ref, String fleetId) async {
  final vehicles = await ref.watch(fleetVehiclesProvider(fleetId).future);
  // One vehicle's papers failing to load doesn't blank the others.
  final documents = await Future.wait([
    for (final v in vehicles)
      ref
          .watch(vehicleDocumentsProvider(v.id).future)
          .then<List<VehicleDocumentResponse>?>((d) => d)
          .catchError((Object _) => null),
  ]);
  if (vehicles.isNotEmpty && documents.every((d) => d == null)) {
    // Nothing loaded: show the error, with Retry.
    await ref.watch(vehicleDocumentsProvider(vehicles.first.id).future);
  }
  final today = ref.watch(clockProvider)().toLocal();
  final alerts = [
    for (final (i, v) in vehicles.indexed)
      if (documents[i] case final docs?)
        ...vehicleAlerts(v, docs, today)
      else
        PapersUnavailable(v),
  ];
  // Stable: within a level, vehicles keep the fleet's order.
  return alerts..sort((a, b) => a.level.index.compareTo(b.level.index));
}
