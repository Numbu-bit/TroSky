// Prepares a web build of the passenger app (WEB.md). tool/build_web.sh runs
// both steps:
//
//   dart run tool/web_env.dart settings <template.json> <out.json>
//   dart run tool/web_env.dart policy <settings.json> <build/web/index.html>
//
// settings: starts from a committed template (env/<name>.example.json: only
// public values, such as the API's address and feature flags), then
//   * turns TESTER_MENU off: a public web app never shows the tester menu;
//   * takes API_BASE_URL and WS_BASE_URL (both or neither), MAP_TILE_URL,
//     SENTRY_DSN and HELP_CENTRE_URL from the build's environment (Render's
//     dashboard) when they are set, so they can change without a commit;
//   * refuses settings a browser can't use: not live data, not https/wss,
//     a placeholder or local host. The build fails instead of every visitor
//     getting a blank page.
// It prints which keys it took from the environment, never their values.
//
// policy: puts the page's Content-Security-Policy, which names only the hosts
// in those settings, at the top of the built index.html. Render's headers
// (TroSky/frontend/render.yaml) add frame-ancestors, which a page can't set.

import 'dart:convert';
import 'dart:io';

/// Keys the build's environment may set. Anything else, TESTER_MENU
/// included, comes from the template.
const List<String> fromEnvironment = [
  'API_BASE_URL',
  'WS_BASE_URL',
  'MAP_TILE_URL',
  'SENTRY_DSN',
  'HELP_CENTRE_URL',
];

/// The app's map tiles when MAP_TILE_URL is empty (Env.osmTileUrl).
const String defaultTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Where Flutter fetches fonts for characters the app's own fonts lack.
const String fallbackFonts = 'https://fonts.gstatic.com';

/// Why the settings can't make a working web app.
class WebSettingsError implements Exception {
  WebSettingsError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The settings for a web build: [template] with the overrides set in
/// [environment], checked. [taken] lists the keys the environment set.
({Map<String, Object?> settings, List<String> taken}) webSettings(
  Map<String, Object?> template,
  Map<String, String> environment,
) {
  final settings = Map<String, Object?>.of(template);
  final taken = <String>[];
  for (final key in fromEnvironment) {
    final value = environment[key]?.trim() ?? '';
    if (value.isEmpty) continue;
    settings[key] = value;
    taken.add(key);
  }
  if (taken.contains('API_BASE_URL') != taken.contains('WS_BASE_URL')) {
    throw WebSettingsError(
      'Set API_BASE_URL and WS_BASE_URL together: they are the same server.',
    );
  }
  settings['TESTER_MENU'] = 'false';
  _check(settings);
  return (settings: settings, taken: taken);
}

void _check(Map<String, Object?> settings) {
  final deploy = _text(settings, 'DEPLOY_ENV');
  if (deploy != 'staging' && deploy != 'prod') {
    throw WebSettingsError(
      'DEPLOY_ENV must be staging or prod for the web (got "$deploy").',
    );
  }
  final mode = _text(settings, 'API_MODE');
  if (mode != 'live') {
    throw WebSettingsError('API_MODE must be live for the web (got "$mode").');
  }
  final api = _url(settings, 'API_BASE_URL', 'https', apiPath: true);
  final ws = _url(settings, 'WS_BASE_URL', 'wss', apiPath: true);
  if (api.host != ws.host) {
    throw WebSettingsError(
      'API_BASE_URL and WS_BASE_URL name different hosts '
      '(${api.host}, ${ws.host}): they are the same server.',
    );
  }
  for (final key in ['MAP_TILE_URL', 'SENTRY_DSN', 'HELP_CENTRE_URL']) {
    if (_text(settings, key).isNotEmpty) _url(settings, key, 'https');
  }
}

String _text(Map<String, Object?> settings, String key) =>
    (settings[key] ?? '').toString().trim();

/// Template parts such as `{z}` or `{s}` in a tile URL.
final RegExp _templatePart = RegExp(r'\{[a-z]+\}');

Uri _url(
  Map<String, Object?> settings,
  String key,
  String scheme, {
  bool apiPath = false,
}) {
  final raw = _text(settings, key);
  final uri = Uri.tryParse(raw.replaceAll(_templatePart, '0'));
  if (uri == null || !uri.isScheme(scheme) || uri.host.isEmpty) {
    throw WebSettingsError(
      '$key must be a $scheme:// address with a host (got "$raw").',
    );
  }
  if (_isPlaceholder(uri.host)) {
    throw WebSettingsError(
      '$key points at "${uri.host}", which a visitor\'s browser can\'t '
      'reach. Set the real address.',
    );
  }
  if (apiPath && !uri.path.replaceAll(RegExp(r'/+$'), '').endsWith('/api/v1')) {
    throw WebSettingsError('$key must end in /api/v1 (got "$raw").');
  }
  return uri;
}

bool _isPlaceholder(String host) {
  final name = host.toLowerCase();
  const local = {'localhost', '127.0.0.1', '0.0.0.0', '10.0.2.2', '::1'};
  return local.contains(name) ||
      RegExp(r'(^|\.)example\.(com|org|net)$').hasMatch(name) ||
      RegExp(r'\.(local|test|invalid|localhost)$').hasMatch(name);
}

/// `scheme://host[:port]` of [url]; a `{s}` subdomain becomes `*`.
String originOf(String url) {
  final trimmed = url.trim();
  final uri = Uri.parse(trimmed.replaceAll(_templatePart, '0'));
  final anySubdomain = RegExp(r'^[a-z]+://\{[a-z]+\}\.').hasMatch(trimmed);
  final host = anySubdomain
      ? '*.${uri.host.substring(uri.host.indexOf('.') + 1)}'
      : uri.host;
  return '${uri.scheme}://$host${uri.hasPort ? ':${uri.port}' : ''}';
}

/// The page's Content-Security-Policy for [settings]: the app's own files,
/// and only the hosts it talks to. CanvasKit is served from the site
/// (`--no-web-resources-cdn`) and needs 'wasm-unsafe-eval' to start; the
/// build generates no other code (`--csp`).
String contentSecurityPolicy(Map<String, Object?> settings) {
  final tiles = _text(settings, 'MAP_TILE_URL');
  final tileOrigin = originOf(tiles.isEmpty ? defaultTileUrl : tiles);
  final sentry = _text(settings, 'SENTRY_DSN');
  final connect = <String>{
    "'self'",
    originOf(_text(settings, 'API_BASE_URL')),
    originOf(_text(settings, 'WS_BASE_URL')),
    tileOrigin,
    if (sentry.isNotEmpty) originOf(sentry),
    fallbackFonts,
  };
  return [
    "default-src 'self'",
    "script-src 'self' 'wasm-unsafe-eval'",
    'connect-src ${connect.join(' ')}',
    "img-src 'self' data: blob: $tileOrigin",
    "font-src 'self' data: $fallbackFonts",
    "style-src 'self' 'unsafe-inline'",
    "worker-src 'self' blob:",
    "manifest-src 'self'",
    "object-src 'none'",
    "base-uri 'self'",
    "form-action 'none'",
  ].join('; ');
}

/// [html] with a `<meta>` carrying [policy] first in its `<head>`, ahead of
/// every script the policy covers.
String withPolicy(String html, String policy) {
  if (html.contains('http-equiv="Content-Security-Policy"')) {
    throw WebSettingsError('index.html already has a Content-Security-Policy.');
  }
  final head = RegExp('<head[^>]*>', caseSensitive: false).firstMatch(html);
  if (head == null) throw WebSettingsError('index.html has no <head>.');
  final content = policy.replaceAll('&', '&amp;').replaceAll('"', '&quot;');
  return html.replaceRange(
    head.end,
    head.end,
    '\n  <meta http-equiv="Content-Security-Policy" content="$content">',
  );
}

Map<String, Object?> _readJson(String path) =>
    Map<String, Object?>.from(jsonDecode(File(path).readAsStringSync()) as Map);

void main(List<String> args) {
  try {
    switch (args) {
      case ['settings', final template, final out]:
        final result = webSettings(_readJson(template), Platform.environment);
        File(out).writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(result.settings),
        );
        final taken = result.taken;
        stdout.writeln(
          'web settings: ${result.settings['DEPLOY_ENV']}, tester menu off'
          '${taken.isEmpty ? '' : ', from the environment: ${taken.join(', ')}'}',
        );
      case ['policy', final settingsPath, final index]:
        final policy = contentSecurityPolicy(_readJson(settingsPath));
        final file = File(index);
        file.writeAsStringSync(withPolicy(file.readAsStringSync(), policy));
        // Hosts only, nothing secret: a Sentry DSN's key is not in an origin.
        stdout.writeln('Content-Security-Policy: $policy');
      default:
        stderr.writeln(
          'usage: dart run tool/web_env.dart settings <template.json> <out.json>\n'
          '       dart run tool/web_env.dart policy <settings.json> <index.html>',
        );
        exit(64);
    }
  } on WebSettingsError catch (e) {
    stderr.writeln('web settings: $e');
    exit(1);
  }
}
