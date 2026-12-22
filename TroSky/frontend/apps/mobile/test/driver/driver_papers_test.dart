// The driver's papers after sign-up (decision 68): reasons on the approval
// screen, renewing insurance, and Home's reminders.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/driver_documents.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/presentation/awaiting_approval_screen.dart';
import 'package:mobile/driver/presentation/driver_documents_screen.dart';
import 'package:mobile/driver/presentation/driver_home_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../helpers/fakes.dart';
import 'driver_screens_test.dart' show openDriverHome, settle;

final expiredInsurance = InsuranceStandingResponse(
  status: InsuranceStatus.expired,
  expiryDate: DateTime(2026, 12, 3),
  renewBy: DateTime(2027, 1, 2),
);

/// The driver uploaded a photo and an admin sent it back.
void sendBackPhoto(TestWorld w) {
  w.backend
    ..uploadDriverDocument(
      w.backend
          .login(
            const LoginRequest(
              identifier: MockBackend.driverPhone,
              password: MockBackend.seedPassword,
            ),
          )
          .valueOrNull!
          .accessToken,
      documentType: DocumentType.profilePhoto,
      size: 10,
      filename: 'photo-photo.jpg',
      contentType: 'image/jpeg',
    )
    ..reviewDriverDocuments(
      DocumentType.profilePhoto,
      DocumentStatus.rejected,
      reason: 'Your face is in shadow.',
    );
}

Future<void> _openApproval(WidgetTester tester) async {
  final router =
      tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
          as GoRouter;
  router.go('/driver/awaiting-approval');
  await settle(tester);
  expect(find.byType(AwaitingApprovalScreen), findsOneWidget);
}

VehicleDocumentResponse _doc(
  DocumentType type,
  DocumentStatus status, {
  DateTime? expiry,
  DocumentSide? side,
  int minute = 0,
}) => VehicleDocumentResponse(
  id: '$type-$side-$minute',
  documentType: type,
  side: side,
  status: status,
  originalFilename: 'IMG_1.jpg',
  mimeType: 'image/jpeg',
  fileSizeBytes: 10,
  expiryDate: expiry,
  createdAt: DateTime.utc(2026, 12, 1, 9, minute),
);

void main() {
  test('sides come from the server, whatever the file is called', () {
    final standing = standingOf(DriverDocumentKind.licence, [
      _doc(
        DocumentType.driverLicense,
        DocumentStatus.rejected,
        side: DocumentSide.back,
      ),
      for (final minute in [1, 2])
        _doc(
          DocumentType.driverLicense,
          DocumentStatus.approved,
          side: DocumentSide.front,
          minute: minute,
        ),
    ]);
    expect(standing.state, DriverDocumentState.rejected);
  });

  group('paperNotice', () {
    final now = DateTime(2026, 12, 16, 10);
    DriverPaperNotice? notice({
      List<VehicleDocumentResponse> documents = const [],
      DateTime? licence,
      InsuranceStandingResponse? insurance,
    }) => paperNotice(
      documents: documents,
      licenceExpiry: licence ?? DateTime(2030),
      insurance: insurance,
      now: now,
    );

    test('nothing to say when all is in date', () {
      expect(notice(), isNull);
      expect(notice(licence: DateTime(2027, 1, 16)), isNull);
      expect(
        notice(
          insurance: const InsuranceStandingResponse(
            status: InsuranceStatus.unknown,
          ),
        ),
        isNull,
      );
    });

    test('30 days before; good through its last day; then expired', () {
      expect(
        notice(licence: DateTime(2027, 1, 15))?.reason,
        DriverPaperNoticeReason.expiresSoon,
      );
      expect(
        notice(licence: DateTime(2026, 12, 16))?.reason,
        DriverPaperNoticeReason.expiresSoon,
      );
      expect(
        notice(licence: DateTime(2026, 12, 15))?.reason,
        DriverPaperNoticeReason.expired,
      );
    });

    test('expired insurance first; quiet once the renewal is in review', () {
      final first = notice(
        licence: DateTime(2026, 12, 1),
        insurance: expiredInsurance,
      )!;
      expect(first.kind, DriverDocumentKind.insurance);
      expect(first.renewBy, DateTime(2027, 1, 2));
      expect(
        notice(
          insurance: expiredInsurance,
          documents: [
            _doc(DocumentType.vehicleInsurance, DocumentStatus.pending),
          ],
        ),
        isNull,
      );
    });

    test('the date an admin confirmed wins over the one typed at sign-up', () {
      expect(
        notice(
          licence: DateTime(2026, 12, 1),
          documents: [
            _doc(
              DocumentType.driverLicense,
              DocumentStatus.approved,
              expiry: DateTime(2029),
            ),
          ],
        ),
        isNull,
      );
    });
  });

  testWidgets('not approved: each document with its reason, and the way to '
      'upload again', (tester) async {
    final w = await openDriverHome(tester);
    sendBackPhoto(w);
    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.rejected);
    await _openApproval(tester);
    expect(find.text('Not approved'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Your face is in shadow.'),
      200,
    );
    final upload = find.byKey(const Key('driverAwaitingUploadDocs'));
    await tester.scrollUntilVisible(upload, 200);
    await tester.tap(upload);
    await settle(tester);
    expect(find.byType(DriverDocumentsScreen), findsOneWidget);
  });

  testWidgets('blocked for insurance: says so and opens the insurance '
      'upload', (tester) async {
    final w = await openDriverHome(tester);
    w.backend
      ..insurance = InsuranceStandingResponse(
        status: InsuranceStatus.blocked,
        expiryDate: DateTime(2026, 11, 3),
      )
      ..setDriverStatus(MockBackend.driverPhone, ApprovalStatus.suspended);
    await _openApproval(tester);
    expect(find.text('Renew your insurance'), findsOneWidget);
    expect(find.textContaining('Nov 3, 2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('driverAwaitingUploadDocs')));
    await settle(tester);
    expect(
      tester
          .widget<DriverDocumentUploadScreen>(
            find.byType(DriverDocumentUploadScreen),
          )
          .kind,
      DriverDocumentKind.insurance,
    );
  });

  testWidgets('on hold for another reason: contact support', (tester) async {
    final w = await openDriverHome(tester);
    w.backend.setDriverStatus(
      MockBackend.driverPhone,
      ApprovalStatus.suspended,
    );
    await _openApproval(tester);
    expect(find.text('Account on hold'), findsOneWidget);
  });

  testWidgets('on hold, then no connection at the next check: still says on '
      'hold', (tester) async {
    var offline = false;
    final w = await openDriverHome(
      tester,
      overrides: [
        driverProfileProvider.overrideWith((ref) async {
          ref.watch(driverAccountProvider);
          return offline
              ? const Err(NetworkFailure())
              : ref.read(driverRepositoryProvider).getMe();
        }),
      ],
    );
    w.backend.setDriverStatus(
      MockBackend.driverPhone,
      ApprovalStatus.suspended,
    );
    await _openApproval(tester);
    offline = true;
    await tester.pump(const Duration(minutes: 1));
    await settle(tester);
    expect(find.text('Account on hold'), findsOneWidget);
    expect(find.textContaining('connection'), findsOneWidget);
  });

  test('a side the server knows of, without the other: still to be sent', () {
    VehicleDocumentResponse front(DocumentStatus status) =>
        _doc(DocumentType.driverLicense, status, side: DocumentSide.front);
    for (final status in [DocumentStatus.pending, DocumentStatus.approved]) {
      expect(
        standingOf(DriverDocumentKind.licence, [front(status)]).state,
        DriverDocumentState.missing,
      );
    }
    expect(
      standingOf(DriverDocumentKind.licence, [
        front(DocumentStatus.pending),
        _doc(
          DocumentType.driverLicense,
          DocumentStatus.pending,
          side: DocumentSide.back,
        ),
      ]).state,
      DriverDocumentState.pending,
    );
  });

  testWidgets('waiting: checks by itself and opens Home once approved; fits '
      'large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final w = await openDriverHome(tester);
    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.pending);
    await _openApproval(tester);
    expect(find.byKey(const Key('driverAwaitingPapers')), findsOneWidget);
    expect(tester.takeException(), isNull);

    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.approved);
    await tester.pump(const Duration(minutes: 1));
    await settle(tester);
    expect(find.byType(DriverHomeScreen), findsOneWidget);
  });

  testWidgets('Home reminds of expired insurance and opens its upload', (
    tester,
  ) async {
    final w = await openDriverHome(tester);
    expect(find.byKey(const Key('driverPaperNotice')), findsNothing);
    w.backend.insurance = expiredInsurance;
    ProviderScope.containerOf(
      tester.element(find.byType(TroskyMobileApp)),
    ).invalidate(driverInsuranceProvider);
    await settle(tester);
    expect(find.textContaining('Renew it by Jan 2, 2027'), findsOneWidget);
    await tester.ensureVisible(find.text('Upload'));
    await tester.pump();
    await tester.tap(find.text('Upload'));
    await settle(tester);
    expect(find.byType(DriverDocumentUploadScreen), findsOneWidget);
  });
}
