// P-21c Trusted contacts: empty, list, add (with the number normalised)
// and remove.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/application/identity_providers.dart';
import 'package:mobile/passenger/account/presentation/trusted_contacts_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';

class _Failing implements TrustedContactsRepository {
  @override
  Future<Result<List<EmergencyContactResponse>>> list() async =>
      const Err(NetworkFailure());

  @override
  Future<Result<EmergencyContactResponse>> add(
    EmergencyContactCreateRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());

  @override
  Future<Result<void>> delete(String contactId) async =>
      const Err(NetworkFailure());
}

class _Recording extends MockTrustedContactsRepository {
  EmergencyContactCreateRequest? added;
  String? key;

  @override
  Future<Result<EmergencyContactResponse>> add(
    EmergencyContactCreateRequest request, {
    required String idempotencyKey,
  }) {
    added = request;
    key = idempotencyKey;
    return super.add(request, idempotencyKey: idempotencyKey);
  }
}

class _Slow extends MockTrustedContactsRepository {
  final gate = Completer<void>();

  @override
  Future<Result<List<EmergencyContactResponse>>> list() async {
    await gate.future;
    return super.list();
  }
}

Future<void> _open(
  WidgetTester tester,
  TrustedContactsRepository repo, {
  bool settle = true,
}) async {
  setScreenSize(tester, const Size(390, 844));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [trustedContactsRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const TrustedContactsScreen(),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('lists contacts with their number and the primary chip', (
    tester,
  ) async {
    await _open(tester, MockTrustedContactsRepository());
    expect(find.text('Ama Asante'), findsOneWidget);
    expect(find.text('+233 24 412 3456 · Sister'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);
  });

  testWidgets('add: checks the fields, sends E.164, shows the new one', (
    tester,
  ) async {
    final repo = _Recording();
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('trustedContactsAdd')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('trustedContactSave')));
    await tester.pumpAndSettle();
    expect(find.text('Enter their name.'), findsOneWidget);
    expect(repo.added, isNull);

    await tester.enterText(
      find.byKey(const Key('trustedContactName')),
      'Kojo Mensah',
    );
    await tester.enterText(
      find.byKey(const Key('trustedContactPhone')),
      '024 555 1234',
    );
    await tester.tap(find.byKey(const Key('trustedContactSave')));
    await tester.pumpAndSettle();

    expect(repo.added!.phoneNumber, '+233245551234');
    expect(repo.added!.relationshipLabel, isNull);
    expect(find.text('Kojo Mensah'), findsOneWidget);
  });

  testWidgets('remove asks first', (tester) async {
    await _open(tester, MockTrustedContactsRepository());
    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Ama Asante?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TroskyButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.text('No trusted contacts yet'), findsOneWidget);
  });

  testWidgets('loading: a spinner until the list comes', (tester) async {
    final repo = _Slow();
    await _open(tester, repo, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ama Asante'), findsOneWidget);
  });

  testWidgets('load failed: a message and Retry', (tester) async {
    await _open(tester, _Failing());
    expect(find.text('Couldn’t load your trusted contacts.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  // P-21c is derived (no Figma frame): these goldens go to
  // design/P-21c/derived/ for the owner to approve.
  group('goldens 390', () {
    Future<void> shot(WidgetTester tester, String name) async {
      debugDisableShadows = false;
      try {
        await expectLater(
          find.byType(TrustedContactsScreen),
          matchesGoldenFile('goldens/trusted_contacts_${name}_390.png'),
        );
      } finally {
        debugDisableShadows = true;
      }
    }

    testWidgets('list', tags: ['golden'], (tester) async {
      await _open(tester, MockTrustedContactsRepository());
      await shot(tester, 'list');
    });

    testWidgets('empty', tags: ['golden'], (tester) async {
      final repo = MockTrustedContactsRepository();
      await repo.delete('mock-contact-1');
      await _open(tester, repo);
      await shot(tester, 'empty');
    });

    testWidgets('add sheet', tags: ['golden'], (tester) async {
      await _open(tester, MockTrustedContactsRepository());
      await tester.tap(find.byKey(const Key('trustedContactsAdd')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/trusted_contacts_add_390.png'),
      );
    });

    testWidgets('load failed', tags: ['golden'], (tester) async {
      await _open(tester, _Failing());
      await shot(tester, 'error');
    });
  });
}
