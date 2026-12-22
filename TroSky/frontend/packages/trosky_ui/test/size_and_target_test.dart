import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// Decision 81: nothing people read is under 11 px, and nothing they tap is
/// under 48 px.
void main() {
  test('no screen uses a text style under 11 px', () {
    // map_markers.dart draws the number on the map pins, part of the drawing;
    // the others draw the OpenStreetMap credit.
    final small = RegExp(r'TroskyTypography\.(body|heading|mono)(\d|10)[A-Z]');
    final found = <String>[];
    for (final lib in [
      '../../apps/mobile/lib',
      '../../apps/fleet_web/lib',
      'lib/src/components',
    ]) {
      for (final file in Directory(lib).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final path = file.path.replaceAll(r'\', '/');
        if (path.contains('/debug/') ||
            path.endsWith('map_markers.dart') ||
            path.endsWith('osm_attribution.dart') ||
            path.endsWith('fleet_map.dart') ||
            path.endsWith('driver_map.dart')) {
          continue;
        }
        for (final (i, line) in file.readAsLinesSync().indexed) {
          if (small.hasMatch(line)) found.add('$path:${i + 1} ${line.trim()}');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('pills, chips and tabs are 48 px to tap, text ×$scale', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: TroskyTheme.light(),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: scale,
            maxScaleFactor: scale,
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TroskyFilterPill(
                    label: 'Now',
                    selected: true,
                    onPressed: () {},
                  ),
                  TroskyRouteChip(label: 'Madina → Circle', onPressed: () {}),
                  TroskyDashedButton(label: 'Show 2 more', onPressed: () {}),
                  TroskySegmentedTabs(
                    labels: const ['Upcoming', 'Past'],
                    selected: 0,
                    onSelected: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
