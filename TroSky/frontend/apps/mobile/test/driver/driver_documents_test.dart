// D-02 Driver documents (decision 45): where each paper stands, the upload
// page per paper, and the ways in (Profile, Waiting for approval).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/driver/application/driver_documents.dart';
import 'package:mobile/driver/presentation/awaiting_approval_screen.dart';
import 'package:mobile/driver/presentation/driver_documents_screen.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'driver_screens_test.dart' show openDriverHome, settle;

// A real 1x1 PNG, so the preview decodes.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakePicker implements PhotoPicker {
  final calls = <({bool camera, bool front, String stem})>[];

  @override
  Future<PhotoPick> pick({
    required bool camera,
    required String stem,
    bool front = false,
  }) async {
    calls.add((camera: camera, front: front, stem: stem));
    return PhotoPick(photo: uploadPhotoFrom(_png, stem));
  }
}

/// Fails the upload whose number is in [failOn] (1-based), then works.
class _Drivers implements DriverRepository {
  _Drivers(
    this._inner, {
    this.failOn = const {},
    this.failList,
    this.refuse = false,
  });
  final DriverRepository _inner;
  final Set<int> failOn;
  final bool Function()? failList;

  /// Answers every upload as the server does a bad file.
  final bool refuse;
  final sent = <String>[];
  final sides = <DocumentSide>[];
  var _calls = 0;

  @override
  Future<Result<List<VehicleDocumentResponse>>> myDocuments() async =>
      (failList?.call() ?? false)
      ? const Err(NetworkFailure())
      : _inner.myDocuments();

  @override
  Future<Result<DriverResponse>> getMe() => _inner.getMe();

  @override
  Future<Result<InsuranceStandingResponse>> myInsurance() =>
      _inner.myInsurance();

  @override
  Future<Result<VehicleDocumentResponse>> uploadMyDocument({
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
    DocumentSide? side,
  }) async {
    if (side != null) sides.add(side);
    _calls++;
    if (failOn.contains(_calls)) return const Err(NetworkFailure());
    if (refuse) {
      return const Err(
        ValidationFailure(
          code: 'FILE_VALIDATION_ERROR',
          message: 'The uploaded file exceeds the maximum of 10485760 bytes.',
        ),
      );
    }
    sent.add(filename);
    return _inner.uploadMyDocument(
      documentType: documentType,
      bytes: bytes,
      filename: filename,
      contentType: contentType,
      expiryDate: expiryDate,
      side: side,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VehicleDocumentResponse _doc(
  DocumentType type,
  DocumentStatus status, {
  int minute = 0,
  String? reason,
  String file = 'f.jpg',
}) => VehicleDocumentResponse(
  id: 'id-$type-$minute',
  documentType: type,
  status: status,
  originalFilename: file,
  mimeType: 'image/jpeg',
  fileSizeBytes: 10,
  rejectionReason: reason,
  createdAt: DateTime.utc(2026, 12, 20, 10, minute),
);

GoRouter _router(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
        as GoRouter;

void main() {
  group('standingOf', () {
    test('nothing uploaded is missing', () {
      expect(
        standingOf(DriverDocumentKind.licence, const []).state,
        DriverDocumentState.missing,
      );
    });

    test('both sides approved is approved; one side waiting is pending', () {
      final approved = [
        _doc(DocumentType.driverLicense, DocumentStatus.approved),
        _doc(DocumentType.driverLicense, DocumentStatus.approved, minute: 1),
      ];
      expect(
        standingOf(DriverDocumentKind.licence, approved).state,
        DriverDocumentState.approved,
      );
      expect(
        standingOf(DriverDocumentKind.licence, [
          ...approved,
          _doc(DocumentType.driverLicense, DocumentStatus.pending, minute: 2),
        ]).state,
        DriverDocumentState.pending,
      );
    });

    test('a side sent back counts for the document, with the reason', () {
      final standing = standingOf(DriverDocumentKind.ghanaCard, [
        _doc(DocumentType.ghanaCard, DocumentStatus.approved),
        _doc(
          DocumentType.ghanaCard,
          DocumentStatus.rejected,
          minute: 1,
          reason: 'Blurry',
        ),
      ]);
      expect(standing.state, DriverDocumentState.rejected);
      expect(standing.rejectionReason, 'Blurry');
      // A newer upload replaces the one sent back.
      expect(
        standingOf(DriverDocumentKind.ghanaCard, [
          _doc(DocumentType.ghanaCard, DocumentStatus.rejected),
          _doc(DocumentType.ghanaCard, DocumentStatus.pending, minute: 1),
          _doc(DocumentType.ghanaCard, DocumentStatus.pending, minute: 2),
        ]).state,
        DriverDocumentState.pending,
      );
    });

    test('sides pair by name: a new front with no back yet is pending, '
        'and an old back never stands in for it', () {
      VehicleDocumentResponse side(String name, DocumentStatus s, int m) =>
          _doc(DocumentType.driverLicense, s, minute: m, file: name);
      final docs = [
        side('licence-front.jpg', DocumentStatus.approved, 0),
        side('licence-back.jpg', DocumentStatus.approved, 1),
        side('licence-front.jpg', DocumentStatus.approved, 2),
      ];
      expect(
        standingOf(DriverDocumentKind.licence, docs).state,
        DriverDocumentState.approved,
      );
      expect(
        standingOf(DriverDocumentKind.licence, [
          side('licence-front.jpg', DocumentStatus.pending, 3),
        ]).state,
        DriverDocumentState.pending,
      );
      // The back sent back two uploads ago still counts: fronts since
      // don't replace it.
      expect(
        standingOf(DriverDocumentKind.licence, [
          side('licence-back.jpg', DocumentStatus.rejected, 0),
          side('licence-front.jpg', DocumentStatus.approved, 1),
          side('licence-front.jpg', DocumentStatus.approved, 2),
        ]).state,
        DriverDocumentState.rejected,
      );
    });

    test('progress and what still needs the driver', () {
      final docs = [
        _doc(DocumentType.driverLicense, DocumentStatus.approved),
        _doc(DocumentType.ghanaCard, DocumentStatus.pending),
        _doc(DocumentType.profilePhoto, DocumentStatus.approved),
      ];
      expect(requiredApproved(docs), (2, 3));
      expect(needsAction(docs), isFalse);
      expect(needsAction(docs.take(2).toList()), isTrue);
    });
  });

  group('screens', () {
    late _FakePicker picker;
    setUp(() => picker = _FakePicker());

    testWidgets('the list: each paper with its status', (tester) async {
      await openDriverHome(
        tester,
        overrides: [photoPickerProvider.overrideWithValue(picker)],
      );
      _router(tester).push('/driver/documents');
      await settle(tester);
      expect(find.byType(DriverDocumentsScreen), findsOneWidget);
      // The seeded driver: licence and Ghana Card approved, no photo yet,
      // the police report in review; no insurance either.
      expect(find.text('2 of 3 required documents approved'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(2));
      await tester.scrollUntilVisible(find.text('In review'), 200);
      expect(find.text('In review'), findsOneWidget);
    });

    testWidgets('a selfie: front camera only, then back to the list in '
        'review', (tester) async {
      await openDriverHome(
        tester,
        overrides: [photoPickerProvider.overrideWithValue(picker)],
      );
      _router(tester).push('/driver/documents/photo');
      await settle(tester);
      expect(find.byType(DriverDocumentUploadScreen), findsOneWidget);
      // No gallery for a selfie.
      expect(find.text('Choose from gallery'), findsNothing);
      await tester.tap(find.text('Take photo'));
      await settle(tester);
      expect(picker.calls.single.front, isTrue);
      expect(picker.calls.single.camera, isTrue);

      await tester.tap(find.byKey(const Key('driverDocSubmit')));
      await settle(tester);
      expect(find.byType(DriverDocumentUploadScreen), findsNothing);
      expect(
        find.text("Sent. We'll let you know once it's checked."),
        findsOneWidget,
      );
    });

    testWidgets('a licence needs both sides and the expiry date; a dropped '
        'connection resends only the side that failed', (tester) async {
      late _Drivers drivers;
      await openDriverHome(
        tester,
        overrides: [
          photoPickerProvider.overrideWithValue(picker),
          driverRepositoryProvider.overrideWith(
            (ref) => drivers = _Drivers(
              MockDriverRepository(
                ref.watch(mockBackendProvider),
                tokens: () => ref.read(tokenManagerProvider),
              ),
              failOn: {2},
            ),
          ),
        ],
      );
      _router(tester).push('/driver/documents/licence');
      await settle(tester);

      final submit = find.byKey(const Key('driverDocSubmit'));
      for (final side in ['front', 'back']) {
        final slot = find.byKey(Key('driverDocSlot_$side'));
        await tester.ensureVisible(slot);
        await tester.tap(
          find.descendant(of: slot, matching: find.text('Choose from gallery')),
        );
        await settle(tester);
      }
      expect(picker.calls.map((c) => c.stem), [
        'licence-front',
        'licence-back',
      ]);
      // No date yet: Send stays off.
      await tester.ensureVisible(submit);
      await tester.tap(submit, warnIfMissed: false);
      await settle(tester);
      expect(drivers.sent, isEmpty);

      await tester.ensureVisible(find.byKey(const Key('driverDocExpiry')));
      await tester.tap(find.byKey(const Key('driverDocExpiry')));
      await settle(tester);
      await tester.tap(find.text('OK'));
      await settle(tester);

      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await settle(tester);
      expect(drivers.sent, ['licence-front.png']);
      expect(
        find.text(
          "We couldn't send your document. Check your connection and try "
          'again.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(submit);
      await settle(tester);
      await tester.tap(submit);
      await settle(tester);
      expect(drivers.sent, ['licence-front.png', 'licence-back.png']);
      // The back twice: its first try failed.
      expect(drivers.sides, [
        DocumentSide.front,
        DocumentSide.back,
        DocumentSide.back,
      ]);
      expect(find.byType(DriverDocumentUploadScreen), findsNothing);
    });

    testWidgets('the list failing shows Retry, which loads it again', (
      tester,
    ) async {
      var fail = true;
      await openDriverHome(
        tester,
        overrides: [
          driverRepositoryProvider.overrideWith(
            (ref) => _Drivers(
              MockDriverRepository(
                ref.watch(mockBackendProvider),
                tokens: () => ref.read(tokenManagerProvider),
              ),
              failList: () => fail,
            ),
          ),
        ],
      );
      _router(tester).push('/driver/documents');
      await settle(tester);
      expect(find.text('Retry'), findsWidgets);
      expect(find.text('Not uploaded'), findsNothing);
      fail = false;
      await tester.tap(find.text('Retry').last);
      await settle(tester);
      expect(find.text('Not uploaded'), findsNWidgets(2));
    });

    testWidgets('a file the server refuses gets plain words, not its own', (
      tester,
    ) async {
      await openDriverHome(
        tester,
        overrides: [
          photoPickerProvider.overrideWithValue(picker),
          driverRepositoryProvider.overrideWith(
            (ref) => _Drivers(
              MockDriverRepository(
                ref.watch(mockBackendProvider),
                tokens: () => ref.read(tokenManagerProvider),
              ),
              refuse: true,
            ),
          ),
        ],
      );
      _router(tester).push('/driver/documents/photo');
      await settle(tester);
      await tester.tap(find.text('Take photo'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('driverDocSubmit')));
      await settle(tester);
      expect(
        find.text(
          "We couldn't use that photo. Retake it in good light and try again.",
        ),
        findsOneWidget,
      );
      expect(find.textContaining('bytes'), findsNothing);
    });

    testWidgets('an unknown paper goes to the list', (tester) async {
      await openDriverHome(tester);
      _router(tester).push('/driver/documents/passport');
      await settle(tester);
      expect(find.byType(DriverDocumentsScreen), findsOneWidget);
      expect(find.byType(DriverDocumentUploadScreen), findsNothing);
    });

    testWidgets('Profile opens the list', (tester) async {
      await openDriverHome(tester);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      final button = find.byKey(const Key('driverProfileManageDocuments'));
      await tester.scrollUntilVisible(button, 200);
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
      expect(find.byType(DriverDocumentsScreen), findsOneWidget);
    });

    testWidgets('waiting for approval asks for the missing papers', (
      tester,
    ) async {
      final w = await openDriverHome(tester);
      w.backend.setDriverStatus(
        MockBackend.driverPhone,
        ApprovalStatus.pending,
      );
      _router(tester).go('/driver/awaiting-approval');
      await settle(tester);
      expect(find.byType(AwaitingApprovalScreen), findsOneWidget);
      // The seeded driver has no profile photo yet.
      expect(
        find.byKey(const Key('driverAwaitingDocsMissing')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('driverAwaitingUploadDocs')));
      await settle(tester);
      expect(find.byType(DriverDocumentsScreen), findsOneWidget);
    });

    testWidgets('both pages fit at 1.3x text on a 360 px phone', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openDriverHome(
        tester,
        overrides: [photoPickerProvider.overrideWithValue(picker)],
      );
      _router(tester).push('/driver/documents');
      await settle(tester);
      await tester.scrollUntilVisible(find.text('In review'), 200);
      expect(tester.takeException(), isNull);
      _router(tester).push('/driver/documents/ghanaCard');
      await settle(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('driverDocSubmit')),
        200,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
