import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../tool/web_env.dart';

// The web build's settings and page policy (tool/web_env.dart, WEB.md).
// Paths are relative to apps/mobile, where flutter test runs.
Map<String, Object?> _template(String name) => Map<String, Object?>.from(
  jsonDecode(File('../../env/$name.example.json').readAsStringSync()) as Map,
);

void main() {
  final staging = _template('staging');

  group('webSettings', () {
    test('turns the tester menu off, whatever the template says', () {
      final result = webSettings({...staging, 'TESTER_MENU': 'true'}, {});

      expect(result.settings['TESTER_MENU'], 'false');
      expect(result.taken, isEmpty);
    });

    test('the tester menu cannot be turned on from the environment', () {
      final result = webSettings(staging, {'TESTER_MENU': 'true'});

      expect(result.settings['TESTER_MENU'], 'false');
      expect(result.taken, isEmpty);
    });

    test('the staging template makes settings the app accepts', () {
      final s = webSettings(staging, {}).settings;

      final env = Env.parse(
        apiBaseUrl: s['API_BASE_URL']! as String,
        wsBaseUrl: s['WS_BASE_URL']! as String,
        apiMode: s['API_MODE']! as String,
        deployEnv: s['DEPLOY_ENV']! as String,
        testerMenu: s['TESTER_MENU']! as String,
        mapTileUrl: s['MAP_TILE_URL']! as String,
        helpCentreUrl: s['HELP_CENTRE_URL'] as String?,
      );
      expect(env.apiMode, ApiMode.live);
      expect(env.deployEnv, DeployEnv.staging);
    });

    test('takes the API and its websocket from the environment together', () {
      final result = webSettings(staging, {
        'API_BASE_URL': 'https://api.trosky.africa/api/v1',
        'WS_BASE_URL': 'wss://api.trosky.africa/api/v1',
        'MAP_TILE_URL': 'https://tiles.trosky.africa/{z}/{x}/{y}.png',
      });

      expect(
        result.settings['API_BASE_URL'],
        'https://api.trosky.africa/api/v1',
      );
      expect(result.settings['WS_BASE_URL'], 'wss://api.trosky.africa/api/v1');
      expect(result.taken, ['API_BASE_URL', 'WS_BASE_URL', 'MAP_TILE_URL']);
    });

    test('ignores empty values in the environment', () {
      final result = webSettings(staging, {
        'API_BASE_URL': '',
        'WS_BASE_URL': ' ',
        'SENTRY_DSN': '',
      });

      expect(result.taken, isEmpty);
      expect(result.settings['API_BASE_URL'], staging['API_BASE_URL']);
    });

    test('refuses the API without its websocket, and the other way', () {
      expect(
        () => webSettings(staging, {
          'API_BASE_URL': 'https://api.trosky.africa/api/v1',
        }),
        throwsA(isA<WebSettingsError>()),
      );
      expect(
        () => webSettings(staging, {
          'WS_BASE_URL': 'wss://api.trosky.africa/api/v1',
        }),
        throwsA(isA<WebSettingsError>()),
      );
    });

    final refused = <String, Map<String, String>>{
      'an http API (mixed content)': {
        'API_BASE_URL': 'http://api.trosky.africa/api/v1',
        'WS_BASE_URL': 'wss://api.trosky.africa/api/v1',
      },
      'a ws:// websocket': {
        'API_BASE_URL': 'https://api.trosky.africa/api/v1',
        'WS_BASE_URL': 'ws://api.trosky.africa/api/v1',
      },
      'an API without /api/v1': {
        'API_BASE_URL': 'https://api.trosky.africa',
        'WS_BASE_URL': 'wss://api.trosky.africa/api/v1',
      },
      'two different servers': {
        'API_BASE_URL': 'https://api.trosky.africa/api/v1',
        'WS_BASE_URL': 'wss://other.trosky.africa/api/v1',
      },
      'a local server': {
        'API_BASE_URL': 'https://localhost/api/v1',
        'WS_BASE_URL': 'wss://localhost/api/v1',
      },
      'a placeholder host': {
        'API_BASE_URL': 'https://api.trosky.test.example.net/api/v1',
        'WS_BASE_URL': 'wss://api.trosky.test.example.net/api/v1',
      },
      'an http map': {'MAP_TILE_URL': 'http://tiles.trosky.africa/{z}/{x}/{y}'},
      'an http help centre': {'HELP_CENTRE_URL': 'http://trosky.africa/help'},
    };
    refused.forEach((what, environment) {
      test('refuses $what', () {
        expect(
          () => webSettings(staging, environment),
          throwsA(isA<WebSettingsError>()),
        );
      });
    });

    test('refuses mock data', () {
      expect(
        () => webSettings({...staging, 'API_MODE': 'mock'}, {}),
        throwsA(isA<WebSettingsError>()),
      );
    });

    test('refuses the prod template until it names a real server', () {
      expect(
        () => webSettings(_template('prod'), {}),
        throwsA(isA<WebSettingsError>()),
      );
    });
  });

  group('contentSecurityPolicy', () {
    final settings = webSettings(staging, {}).settings;
    final policy = contentSecurityPolicy(settings);
    Map<String, List<String>> directives(String policy) => {
      for (final part in policy.split(';').map((p) => p.trim()))
        part.split(' ').first: part.split(' ').skip(1).toList(),
    };

    test('scripts come from the site only', () {
      expect(directives(policy)['script-src'], [
        "'self'",
        "'wasm-unsafe-eval'",
      ]);
      expect(policy, isNot(contains("'unsafe-eval'")));
      expect(policy, isNot(contains('www.gstatic.com')));
    });

    test('connects only to the site, the API, the map and the fonts', () {
      expect(directives(policy)['connect-src'], [
        "'self'",
        'https://trosky-api.onrender.com',
        'wss://trosky-api.onrender.com',
        'https://tile.openstreetmap.org',
        'https://fonts.gstatic.com',
      ]);
    });

    test('adds the Sentry host, without the DSN key', () {
      final withSentry = contentSecurityPolicy({
        ...settings,
        'SENTRY_DSN': 'https://0123abcd@o42.ingest.de.sentry.io/7',
      });

      expect(
        directives(withSentry)['connect-src'],
        contains('https://o42.ingest.de.sentry.io'),
      );
      expect(withSentry, isNot(contains('0123abcd')));
    });

    test('a {s} tile server allows its subdomains, nothing wider', () {
      final p = contentSecurityPolicy({
        ...settings,
        'MAP_TILE_URL': 'https://{s}.tile.example-maps.africa/{z}/{x}/{y}.png',
      });

      expect(
        directives(p)['img-src'],
        contains('https://*.tile.example-maps.africa'),
      );
      expect(p.split(' '), isNot(contains('*')));
    });

    test('leaves frame-ancestors to the server (a page cannot set it)', () {
      expect(policy, isNot(contains('frame-ancestors')));
      expect(directives(policy)['object-src'], ["'none'"]);
      expect(directives(policy)['base-uri'], ["'self'"]);
    });
  });

  group('withPolicy', () {
    final page = File('web/index.html').readAsStringSync();

    test('the page has no inline script for the policy to block', () {
      final scripts = RegExp(r'<script([^>]*)>').allMatches(page);
      expect(scripts, isNotEmpty);
      for (final script in scripts) {
        expect(script.group(1), contains('src='));
      }
    });

    test('puts the policy first in <head>, ahead of every script', () {
      final html = withPolicy(page, "default-src 'self'");
      final meta = html.indexOf('http-equiv="Content-Security-Policy"');

      expect(meta, greaterThan(html.indexOf('<head>')));
      expect(meta, lessThan(html.indexOf('<base')));
      expect(meta, lessThan(html.indexOf('<script')));
      expect(html, contains('''content="default-src 'self'"'''));
    });

    test('escapes quotes and refuses a second policy', () {
      final html = withPolicy('<head></head>', 'a "b" & c');

      expect(html, contains('content="a &quot;b&quot; &amp; c"'));
      expect(() => withPolicy(html, 'x'), throwsA(isA<WebSettingsError>()));
    });
  });

  test('both build_web.sh scripts use the Flutter version CI uses', () {
    String pin(String path, RegExp pattern) =>
        pattern.firstMatch(File(path).readAsStringSync())!.group(1)!;

    final ci = pin(
      '../../../../.github/workflows/frontend.yml',
      RegExp(r'FLUTTER_VERSION: "([^"]+)"'),
    );
    // The fleet console's script builds with this tool too.
    for (final script in [
      'tool/build_web.sh',
      '../fleet_web/tool/build_web.sh',
    ]) {
      expect(
        pin(script, RegExp(r'FLUTTER_VERSION="([^"]+)"')),
        ci,
        reason: script,
      );
    }
  });
}
