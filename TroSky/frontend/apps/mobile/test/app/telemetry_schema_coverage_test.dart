import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';

/// Every event the app emits by a literal name must be in the telemetry
/// schema: an unknown name is dropped without a sound, so the dashboard
/// silently never sees it.
void main() {
  test('every emitted event name is in the schema', () {
    // A literal name, or both names of a `cond ? 'a' : 'b'`, passed to
    // TelemetryEvent( or to a local `_emit(` helper that wraps it.
    final emitted = RegExp(
      r"(?:TelemetryEvent|_emit)\(\s*"
      r"(?:[\w.!]+\s*\?\s*'([a-z0-9_]+)'\s*:\s*'([a-z0-9_]+)'|'([a-z0-9_]+)')",
    );
    final names = <String, String>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final m in emitted.allMatches(file.readAsStringSync())) {
        for (final g in [m.group(1), m.group(2), m.group(3)]) {
          if (g != null) names.putIfAbsent(g, () => file.path);
        }
      }
    }
    // The app lock's events go through these paths; make sure the scan
    // sees them, so a change to the pattern can't quietly skip them.
    expect(
      names.keys,
      containsAll(['app_lock_shown', 'app_lock_unlocked', 'app_lock_toggled']),
    );
    expect(names, isNotEmpty);
    final missing = {
      for (final MapEntry(:key, :value) in names.entries)
        if (TelemetryEvent(key).sanitised == null) key: value,
    };
    expect(missing, isEmpty, reason: 'add these to _telemetrySchema');
  });
}
