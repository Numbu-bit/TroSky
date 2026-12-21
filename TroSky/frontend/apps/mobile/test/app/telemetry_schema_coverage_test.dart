import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';

/// Every event the app emits by a literal name must be in the telemetry
/// schema: an unknown name is dropped without a sound, so the dashboard
/// silently never sees it.
void main() {
  test('every emitted event name is in the schema', () {
    final emitted = RegExp(r"TelemetryEvent\(\s*'([a-z0-9_]+)'");
    final names = <String, String>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final m in emitted.allMatches(file.readAsStringSync())) {
        names.putIfAbsent(m.group(1)!, () => file.path);
      }
    }
    expect(names, isNotEmpty);
    final missing = {
      for (final MapEntry(:key, :value) in names.entries)
        if (TelemetryEvent(key).sanitised == null) key: value,
    };
    expect(missing, isEmpty, reason: 'add these to _telemetrySchema');
  });
}
