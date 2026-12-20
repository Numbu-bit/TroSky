// P-21b Ghana Card verification: the form, the photos, sending, and each
// status the check can be in.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/application/identity_providers.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';
import 'package:mobile/passenger/account/presentation/ghana_card_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';

final _jpeg = [0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(64, 0)];

// A real 1x1 PNG, so the preview decodes.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakePicker implements PhotoPicker {
  _FakePicker({this.failure});
  final PhotoPickFailure? failure;
  final calls = <(bool camera, bool front)>[];

  @override
  Future<PhotoPick> pick({
    required bool camera,
    required String stem,
    bool front = false,
  }) async {
    calls.add((camera, front));
    if (failure case final failure?) return PhotoPick(failure: failure);
    return PhotoPick(photo: uploadPhotoFrom(_png, stem));
  }
}

class _FakeRepo implements GhanaCardRepository {
  _FakeRepo(this.current, {this.failure, this.statusFails = false});
  GhanaCardStatusResponse current;
  final AppFailure? failure;
  bool statusFails;
  final keys = <String>[];
  String? sentNumber;
  UploadPhoto? sentFront;
  UploadPhoto? sentSelfie;

  @override
  Future<Result<GhanaCardStatusResponse>> status() async =>
      statusFails ? const Err(NetworkFailure()) : Ok(current);

  @override
  Future<Result<GhanaCardStatusResponse>> submit({
    required String cardNumber,
    required UploadPhoto cardFront,
    required UploadPhoto selfie,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    if (failure case final failure?) return Err(failure);
    sentNumber = cardNumber;
    sentFront = cardFront;
    sentSelfie = selfie;
    current = const GhanaCardStatusResponse(
      status: GhanaCardStatus.pending,
      cardNumber: 'GHA-•••••6789-0',
    );
    return Ok(current);
  }
}

Future<void> _open(
  WidgetTester tester, {
  required _FakeRepo repo,
  _FakePicker? picker,
}) async {
  setScreenSize(tester, const Size(390, 844));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ghanaCardRepositoryProvider.overrideWithValue(repo),
        photoPickerProvider.overrideWithValue(picker ?? _FakePicker()),
      ],
      child: MaterialApp(
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const GhanaCardScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fillForm(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('ghanaCardNumber')),
    '1234567890',
  );
  await tester.pump();
  await tester.tap(
    find.descendant(
      of: find.byKey(const Key('ghanaCardFront')),
      matching: find.text('Choose from gallery'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.descendant(
      of: find.byKey(const Key('ghanaCardSelfie')),
      matching: find.text('Take photo'),
    ),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(
    find.descendant(
      of: find.byKey(const Key('ghanaCardSelfie')),
      matching: find.text('Take photo'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<bool> _submitEnabled(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('ghanaCardSubmit')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  final button = tester.widget<TroskyButton>(
    find.byKey(const Key('ghanaCardSubmit')),
  );
  return button.onPressed != null;
}

void main() {
  test('the formatter types the prefix and dashes', () {
    const formatter = GhanaCardNumberFormatter();
    String typed(String text) => formatter
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(typed('1234567890'), 'GHA-123456789-0');
    expect(typed('gha 123456789 0'), 'GHA-123456789-0');
    expect(typed('12345'), 'GHA-12345');
    expect(typed('123456789012'), 'GHA-123456789-0');
    expect(typed('abc'), '');
  });

  test('only real JPEG and PNG bytes become uploads', () {
    expect(uploadPhotoFrom(_jpeg, 'selfie')!.contentType, 'image/jpeg');
    expect(uploadPhotoFrom(_jpeg, 'selfie')!.filename, 'selfie.jpg');
    final png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0];
    expect(uploadPhotoFrom(png, 'card-front')!.filename, 'card-front.png');
    expect(uploadPhotoFrom('<html>'.codeUnits, 'x'), isNull);
  });

  testWidgets('send: number and both photos, then under review', (
    tester,
  ) async {
    final repo = _FakeRepo(const GhanaCardStatusResponse.unverified());
    final picker = _FakePicker();
    await _open(tester, repo: repo, picker: picker);

    expect(await _submitEnabled(tester), isFalse);
    await _fillForm(tester);
    // The selfie only offers the camera, the front one.
    expect(
      find.descendant(
        of: find.byKey(const Key('ghanaCardSelfie')),
        matching: find.text('Choose from gallery'),
      ),
      findsNothing,
    );
    expect(picker.calls, [(false, false), (true, true)]);
    expect(await _submitEnabled(tester), isTrue);

    await _submitEnabled(tester);
    await tester.tap(find.byKey(const Key('ghanaCardSubmit')));
    await tester.pumpAndSettle();

    expect(repo.sentNumber, 'GHA-123456789-0');
    expect(repo.sentFront!.filename, 'card-front.png');
    expect(repo.sentSelfie!.filename, 'selfie.png');
    expect(find.text('We’re checking your card'), findsOneWidget);
    expect(find.text('Card GHA-•••••6789-0'), findsOneWidget);
  });

  testWidgets('backend not there yet: says so', (tester) async {
    final repo = _FakeRepo(
      const GhanaCardStatusResponse.unverified(),
      failure: const NotFoundFailure(
        code: ghanaCardNotAvailableCode,
        message: 'x',
      ),
    );
    await _open(tester, repo: repo);
    await _fillForm(tester);
    await _submitEnabled(tester);
    await tester.tap(find.byKey(const Key('ghanaCardSubmit')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Ghana Card verification isn’t available yet. Please try again soon.',
      ),
      findsOneWidget,
    );
    // Sending again is the same request: same idempotency key.
    tester
        .widget<TroskyButton>(find.byKey(const Key('ghanaCardSubmit')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.keys, hasLength(2));
    expect(repo.keys.first, repo.keys.last);
  });

  testWidgets('status fails to load: a message, and Retry loads it', (
    tester,
  ) async {
    final repo = _FakeRepo(
      const GhanaCardStatusResponse.unverified(),
      statusFails: true,
    );
    await _open(tester, repo: repo);
    expect(
      find.text('Couldn’t load your verification status.'),
      findsOneWidget,
    );
    repo.statusFails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ghanaCardNumber')), findsOneWidget);
  });

  testWidgets('camera refused: explains and offers the gallery', (
    tester,
  ) async {
    await _open(
      tester,
      repo: _FakeRepo(const GhanaCardStatusResponse.unverified()),
      picker: _FakePicker(failure: PhotoPickFailure.cameraDenied),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('ghanaCardFront')),
        matching: find.text('Take photo'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ghanaCardError')), findsOneWidget);
    expect(find.textContaining('Allow it in Settings'), findsOneWidget);
  });

  testWidgets('rejected: the reason, then Send it again opens the form', (
    tester,
  ) async {
    await _open(
      tester,
      repo: _FakeRepo(
        const GhanaCardStatusResponse(
          status: GhanaCardStatus.rejected,
          rejectionReason: 'The photo is blurry.',
        ),
      ),
    );
    expect(find.text('Reason: The photo is blurry.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ghanaCardSendAgain')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ghanaCardNumber')), findsOneWidget);
  });

  testWidgets('verified', (tester) async {
    await _open(
      tester,
      repo: _FakeRepo(
        const GhanaCardStatusResponse(status: GhanaCardStatus.verified),
      ),
    );
    expect(find.text('Your Ghana Card is verified'), findsOneWidget);
    expect(find.byKey(const Key('ghanaCardSubmit')), findsNothing);
  });

  testWidgets('1.3x text on a small phone: no overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    setScreenSize(tester, const Size(360, 640));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ghanaCardRepositoryProvider.overrideWithValue(
            _FakeRepo(const GhanaCardStatusResponse.unverified()),
          ),
          photoPickerProvider.overrideWithValue(_FakePicker()),
        ],
        child: MaterialApp(
          theme: TroskyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GhanaCardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _fillForm(tester);
    expect(tester.takeException(), isNull);
  });

  // P-21b is derived (no Figma frame): these goldens go to
  // design/P-21b/derived/ for the owner to approve.
  group('goldens 390', () {
    Future<void> shot(WidgetTester tester, String name) async {
      debugDisableShadows = false;
      try {
        await expectLater(
          find.byType(GhanaCardScreen),
          matchesGoldenFile('goldens/ghana_card_${name}_390.png'),
        );
      } finally {
        debugDisableShadows = true;
      }
    }

    testWidgets('form, empty', tags: ['golden'], (tester) async {
      await _open(
        tester,
        repo: _FakeRepo(const GhanaCardStatusResponse.unverified()),
      );
      await shot(tester, 'form');
    });

    testWidgets('form, filled', tags: ['golden'], (tester) async {
      await _open(
        tester,
        repo: _FakeRepo(const GhanaCardStatusResponse.unverified()),
      );
      await _fillForm(tester);
      await _submitEnabled(tester);
      await shot(tester, 'filled');
    });

    for (final (name, card) in [
      (
        'pending',
        const GhanaCardStatusResponse(
          status: GhanaCardStatus.pending,
          cardNumber: 'GHA-•••••6789-0',
        ),
      ),
      (
        'verified',
        const GhanaCardStatusResponse(
          status: GhanaCardStatus.verified,
          cardNumber: 'GHA-•••••6789-0',
        ),
      ),
      (
        'rejected',
        const GhanaCardStatusResponse(
          status: GhanaCardStatus.rejected,
          rejectionReason: 'The photo is blurry.',
        ),
      ),
    ]) {
      testWidgets(name, tags: ['golden'], (tester) async {
        await _open(tester, repo: _FakeRepo(card));
        await shot(tester, name);
      });
    }
  });
}
