import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// What stock Material widgets look like in the TroSky theme (decision 83).
void main() {
  Future<void> pump(WidgetTester tester, Widget home) =>
      tester.pumpWidget(MaterialApp(theme: TroskyTheme.light(), home: home));

  testWidgets('app bar: white, 18 px bold title, the design back arrow', (
    tester,
  ) async {
    await pump(
      tester,
      Scaffold(
        appBar: AppBar(leading: const BackButton(), title: const Text('Rate')),
      ),
    );
    final title = tester.renderObject<RenderBox>(find.text('Rate'));
    expect(title.hasSize, isTrue);
    final style = DefaultTextStyle.of(tester.element(find.text('Rate'))).style;
    expect(style.fontSize, 18);
    expect(style.color, TroskyColors.ink);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(tester.getSize(find.byType(BackButton)).height, 48);
  });

  testWidgets('messages: ink, docked, readable action', (tester) async {
    await pump(tester, const Scaffold(body: Text('page')));
    ScaffoldMessenger.of(tester.element(find.text('page'))).showSnackBar(
      SnackBar(
        content: const Text('Saved'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Saved'));
    expect(Theme.of(context).snackBarTheme.behavior, SnackBarBehavior.fixed);
    expect(DefaultTextStyle.of(context).style.color, TroskyColors.white);
  });

  testWidgets('fields: rounded outline, and none when a field asks for none', (
    tester,
  ) async {
    await pump(
      tester,
      const Scaffold(
        body: Column(
          children: [
            TextField(decoration: InputDecoration(labelText: 'Name')),
            TextField(decoration: InputDecoration(border: InputBorder.none)),
          ],
        ),
      ),
    );
    final borders = tester
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .map((d) => d.decoration.border)
        .toList();
    expect(borders.first, isA<OutlineInputBorder>());
    expect(borders.last, InputBorder.none);
  });

  testWidgets('dialogs: 18 px bold title and full-size actions', (
    tester,
  ) async {
    await pump(
      tester,
      Scaffold(
        body: AlertDialog(
          title: const Text('End trip?'),
          content: const Text('Passengers have left.'),
          actions: [TextButton(onPressed: () {}, child: const Text('End'))],
        ),
      ),
    );
    final style = DefaultTextStyle.of(
      tester.element(find.text('End trip?')),
    ).style;
    expect(style.fontSize, 18);
    expect(
      tester.getSize(find.byType(TextButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  // A white fill hid the white emergency numbers on the SOS screen.
  test('outlined buttons have no fill of their own', () {
    expect(
      TroskyTheme.light().outlinedButtonTheme.style?.backgroundColor,
      isNull,
    );
  });
}
