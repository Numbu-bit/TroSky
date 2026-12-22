import 'package:flutter/widgets.dart';

import '../tokens/trosky_colors.dart';
import '../tokens/trosky_radii.dart';
import '../tokens/trosky_typography.dart';

/// Colour variants of the `Chip` in Shared.tsx.
enum TroskyChipColor {
  green,
  amber,
  gray,
  red,
  blue;

  Color get background => switch (this) {
    green => TroskyColors.greenA12,
    amber => TroskyColors.amberA15,
    gray => TroskyColors.border,
    red => TroskyColors.redA12,
    blue => TroskyColors.blueA12,
  };

  Color get text => switch (this) {
    green => TroskyColors.textGreenOnTint,
    amber => TroskyColors.textGold,
    gray => TroskyColors.textSecondary,
    red => TroskyColors.textRedOnTint,
    blue => TroskyColors.textBlue,
  };
}

/// Small status pill: `px-2.5 py-0.5 rounded-full text-xs font-semibold`,
/// i.e. 10 × 2 px padding and Inter 12/600 on a 16 px line.
class TroskyChip extends StatelessWidget {
  const TroskyChip({super.key, required this.label, required this.color});

  final String label;
  final TroskyChipColor color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.background,
        borderRadius: BorderRadius.circular(TroskyRadii.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          label,
          style: TroskyTypography.body12SemiBoldH133.copyWith(
            color: color.text,
          ),
        ),
      ),
    );
  }
}
