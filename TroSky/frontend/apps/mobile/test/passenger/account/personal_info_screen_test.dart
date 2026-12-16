// Widget tests for P-22 Personal information: saving a new name must
// update the signed-in session at once (bug-hunt Dec 2026, Bug #1),
// so Profile, Home and the ticket stop showing the old name.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/presentation/personal_info_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

class _FakeRepo extends Fake implements UserRepository {
  _FakeRepo(this.result);

  final Result<UserResponse> result;
  final List<UserProfileUpdateRequest> calls = [];

  @override
  Future<Result<UserResponse>> updateMe(
    UserProfileUpdateRequest request,
  ) async {
    calls.add(request);
    return result;
  }
}

class _StubSession extends SessionController {
  _StubSession(this._initial);
  final SessionState _initial;
  final List<UserResponse> applied = [];

  @override
  Future<SessionState> build() async => _initial;

  @override
  Future<void> applyUpdatedUser(UserResponse user) async {
    applied.add(user);
    state = AsyncData(SessionAuthenticated(user));
  }
}

UserResponse _user(String name) => UserResponse(
  id: 'user-1',
  phoneNumber: '+233244000101',
  email: 'kwame@gmail.com',
  isActive: true,
  phoneVerified: true,
  emailVerified: true,
  roles: const ['passenger'],
  createdAt: DateTime(2026, 1, 1),
  profile: UserProfileResponse(
    fullName: name,
    preferredLanguage: 'en',
    ghanaCardVerified: false,
  ),
);

Future<(ProviderContainer, _StubSession)> _pump(
  WidgetTester tester,
  _FakeRepo repo,
) async {
  final session = _StubSession(SessionAuthenticated(_user('Kwame Mensah')));
  final container = ProviderContainer(
    overrides: [
      userRepositoryProvider.overrideWithValue(repo),
      sessionControllerProvider.overrideWith(() => session),
    ],
  );
  addTearDown(container.dispose);
  // In the app the session is already signed in before P-22 opens.
  await container.read(sessionControllerProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [Locale('en')],
        home: PersonalInfoScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, session);
}

String? _sessionName(ProviderContainer c) {
  final s = c.read(sessionControllerProvider).value;
  return s is SessionAuthenticated ? s.user.profile?.fullName : null;
}

void main() {
  testWidgets('saving a new name updates the session user at once', (
    tester,
  ) async {
    final repo = _FakeRepo(Ok(_user('Kwame Asante')));
    final (container, session) = await _pump(tester, repo);
    expect(find.text('Kwame Mensah'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Kwame Asante ');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repo.calls.single.fullName, 'Kwame Asante');
    expect(session.applied, hasLength(1));
    expect(_sessionName(container), 'Kwame Asante');
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets('a failed save leaves the session user unchanged', (
    tester,
  ) async {
    final repo = _FakeRepo(const Err(NetworkFailure()));
    final (container, session) = await _pump(tester, repo);

    await tester.enterText(find.byType(TextField), 'Kwame Asante');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(session.applied, isEmpty);
    expect(_sessionName(container), 'Kwame Mensah');
  });
}
