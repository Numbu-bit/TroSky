// Writes the settings for a web build of the passenger app (WEB.md).
//
//   dart run tool/web_env.dart <template.json> <out.json>
//
// Starts from a committed template (env/<name>.example.json: only public
// values, such as the API's address and feature flags) and applies:
//   * TESTER_MENU off: a public web app never shows the tester menu;
//   * any of API_BASE_URL, SENTRY_DSN or HELP_CENTRE_URL set in the build's
//     environment (Render's dashboard), so they can change without a commit.
// Prints which keys it took from the environment, never their values.

import 'dart:convert';
import 'dart:io';

const _fromEnvironment = ['API_BASE_URL', 'SENTRY_DSN', 'HELP_CENTRE_URL'];

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/web_env.dart <template.json> <out.json>',
    );
    exit(64);
  }
  final settings = Map<String, Object?>.from(
    jsonDecode(File(args[0]).readAsStringSync()) as Map,
  );
  settings['TESTER_MENU'] = 'false';
  final taken = <String>[];
  for (final key in _fromEnvironment) {
    final value = Platform.environment[key];
    if (value != null && value.isNotEmpty) {
      settings[key] = value;
      taken.add(key);
    }
  }
  File(
    args[1],
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(settings));
  stdout.writeln(
    'web settings: ${settings['DEPLOY_ENV']}, tester menu off'
    '${taken.isEmpty ? '' : ', from the environment: ${taken.join(', ')}'}',
  );
}
