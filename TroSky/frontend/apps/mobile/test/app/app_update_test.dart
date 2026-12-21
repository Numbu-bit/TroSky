// Forced update (audit P0, 20 Dec 2026): a build below the website's
// min_build shows only "Update TroSky"; the last answer holds offline; a
// missing file never locks anyone out.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_update.dart';
import 'package:mobile/app/update_gate.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_api/trosky_api.dart';

class _Client implements AppConfigClient {
  Map<String, dynamic>? answer;
  int fetches = 0;

  @override
  Future<Map<String, dynamic>?> fetch(Uri uri) async {
    fetches++;
    return answer;
  }
}

class _Store implements UpdatePolicyStore {
  UpdatePolicy? saved;

  @override
  Future<UpdatePolicy?> read() async => saved;

  @override
  Future<void> write(UpdatePolicy policy) async => saved = policy;
}

Map<String, dynamic> _config(int minBuild) => {
  'android': {
    'min_build': minBuild,
    'store_url': 'https://play.google.com/store/apps/details?id=com.trosky.app',
  },
  'ios': {'min_build': 0, 'store_url': ''},
};

ProviderContainer _container(_Client client, _Store store, {int build = 40}) {
  final container = ProviderContainer(
    overrides: [
      updatePlatformProvider.overrideWithValue('android'),
      updatePolicyStoreProvider.overrideWithValue(store),
      appConfigClientProvider.overrideWithValue(client),
      appConfigUriProvider.overrideWithValue(
        Uri.parse('https://troskiconnectgh.onrender.com/app-config.json'),
      ),
      currentBuildProvider.overrideWith((ref) async => build),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a supported build runs', () async {
    final c = _container(_Client()..answer = _config(40), _Store());
    expect(await c.read(appUpdateProvider.future), isNull);
  });

  test('a build below min_build must update, with the store page', () async {
    final c = _container(_Client()..answer = _config(41), _Store());
    final update = await c.read(appUpdateProvider.future);
    expect(update, isNotNull);
    expect(update!.storeUrl.toString(), contains('com.trosky.app'));
  });

  test('offline, the last answer still holds', () async {
    final store = _Store()..saved = const UpdatePolicy(minBuild: 50);
    final c = _container(_Client(), store);
    expect(await c.read(appUpdateProvider.future), isNotNull);
  });

  test('no file and no saved answer: the app opens', () async {
    final c = _container(_Client(), _Store());
    expect(await c.read(appUpdateProvider.future), isNull);
  });

  test('a fresh answer is kept for next time', () async {
    final store = _Store();
    final c = _container(_Client()..answer = _config(7), store);
    await c.read(appUpdateProvider.future);
    expect(store.saved?.minBuild, 7);
  });

  test('a malformed file is ignored', () async {
    final c = _container(
      _Client()
        ..answer = {
          'android': {'min_build': 'lots'},
        },
      _Store(),
    );
    expect(await c.read(appUpdateProvider.future), isNull);
  });

  test('only https store links are used', () {
    final policy = UpdatePolicy.fromJson({
      'android': {'min_build': 3, 'store_url': 'http://example.com'},
    }, 'android');
    expect(policy?.minBuild, 3);
    expect(policy?.storeUrl, isNull);
  });

  testWidgets('the gate shows Update TroSky instead of the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appUpdateProvider.overrideWith(_MustUpdate.new)],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: UpdateGate(child: Text('the app')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('the app'), findsNothing);
    expect(find.text('Update TroSky'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
  });
}

class _MustUpdate extends AppUpdateController {
  @override
  Future<RequiredUpdate?> build() async =>
      RequiredUpdate(Uri.parse('https://play.google.com/store'));
}
