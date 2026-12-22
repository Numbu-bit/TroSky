import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';

double _contrast(Color text, Color background, Color under) {
  final behind = Color.alphaBlend(background, under);
  final front = Color.alphaBlend(text, behind);
  final (a, b) = (front.computeLuminance(), behind.computeLuminance());
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) =>
      ColoredBox(key: const Key('card'), color: TroskyColors.surface);
}

/// The light and dark looks (decision 85).
void main() {
  tearDown(() => TroskyColors.useDark(false));

  test('light keeps the values the design has', () {
    expect(TroskyColors.isDark, isFalse);
    expect(TroskyColors.surface, TroskyColors.white);
    expect(TroskyColors.textPrimary, TroskyColors.ink);
    expect(TroskyColors.textSecondary, TroskyColors.textOnWhite);
    expect(TroskyColors.textGreenOnTint, TroskyColors.greenDark);
    expect(TroskyColors.textGreen, TroskyColors.green);
    expect(TroskyColors.textRed, TroskyColors.red);
    expect(TroskyColors.textGold, TroskyColors.goldText);
    expect(TroskyColors.textSuccess, TroskyColors.success);
    expect(TroskyColors.buttonGreen, TroskyColors.green);
    expect(TroskyColors.buttonRed, TroskyColors.red);
    expect(TroskyColors.goOfflineButton, TroskyColors.redA90);
    expect(TroskyColors.textRedOnTint, TroskyColors.redDark);
    expect(TroskyColors.textAmber, TroskyColors.amberTextDeep);
    expect(TroskyColors.textBlue, TroskyColors.blueDark);
    expect(TroskyColors.textLink, TroskyColors.blue);
    expect(TroskyColors.iconNavy, TroskyColors.navy);
    expect(TroskyColors.selectedFill, TroskyColors.navy);
  });

  test('dark text reads at 4.5:1 on cards and on the screen', () {
    TroskyColors.useDark(true);
    final text = {
      'textPrimary': TroskyColors.textPrimary,
      'textSecondary': TroskyColors.textSecondary,
      'textBody': TroskyColors.textBody,
      'textGreen': TroskyColors.textGreen,
      'textGreenOnTint': TroskyColors.textGreenOnTint,
      'textRed': TroskyColors.textRed,
      'textRedOnTint': TroskyColors.textRedOnTint,
      'textGold': TroskyColors.textGold,
      'textSuccess': TroskyColors.textSuccess,
      'textAmber': TroskyColors.textAmber,
      'textBlue': TroskyColors.textBlue,
      'textLink': TroskyColors.textLink,
    };
    for (final MapEntry(key: name, value: color) in text.entries) {
      for (final under in [TroskyColors.surface, TroskyColors.background]) {
        expect(
          _contrast(color, under, under),
          greaterThanOrEqualTo(4.5),
          reason: '$name on $under',
        );
      }
    }
    for (final chip in TroskyChipColor.values) {
      expect(
        _contrast(chip.text, chip.background, TroskyColors.surface),
        greaterThanOrEqualTo(4.5),
        reason: chip.name,
      );
    }
    for (final fill in [
      TroskyColors.selectedFill,
      TroskyColors.buttonGreen,
      TroskyColors.buttonRed,
      TroskyColors.goOfflineButton,
    ]) {
      expect(
        _contrast(TroskyColors.white, fill, TroskyColors.surface),
        greaterThanOrEqualTo(4.5),
        reason: 'white on $fill',
      );
    }
  });

  testWidgets('switching redraws const widgets and keeps their state', (
    tester,
  ) async {
    Widget app({required bool dark}) => TroskyAppearanceScope(
      dark: dark,
      builder: (_) => MaterialApp(
        theme: TroskyTheme.current(),
        home: const Scaffold(
          body: Column(
            children: [
              TextField(),
              SizedBox.square(dimension: 20, child: _Card()),
            ],
          ),
        ),
      ),
    );
    Color card() =>
        tester.widget<ColoredBox>(find.byKey(const Key('card'))).color;

    await tester.pumpWidget(app(dark: false));
    await tester.enterText(find.byType(TextField), 'Madina');
    expect(card(), TroskyColors.white);

    await tester.pumpWidget(app(dark: true));
    await tester.pumpAndSettle();
    expect(card(), TroskyColors.navy);
    expect(find.text('Madina'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.dark,
    );
    expect(TroskySystemUi.darkIcons, TroskySystemUi.lightIcons);

    await tester.pumpWidget(app(dark: false));
    await tester.pumpAndSettle();
    expect(card(), TroskyColors.white);

    await tester.pumpWidget(const SizedBox());
    expect(TroskyColors.isDark, isFalse);
  });
}
