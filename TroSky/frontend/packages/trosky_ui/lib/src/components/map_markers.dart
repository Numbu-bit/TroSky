import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../icons/trosky_icons.dart';
import '../painting/svg_painting.dart';
import '../tokens/trosky_borders.dart';
import '../tokens/trosky_colors.dart';
import '../tokens/trosky_motion.dart';
import '../tokens/trosky_opacity.dart';
import '../tokens/trosky_radii.dart';
import '../tokens/trosky_shadows.dart';
import '../tokens/trosky_typography.dart';
import 'pressable.dart';

/// A vehicle on the map, in the style riders know from Bolt and Uber: a
/// white-rimmed disc with the bus glyph that lifts off the map with a soft
/// shadow, a small arrow on its rim pointing where the vehicle is heading
/// (when known), and a seat-count pill up and to the right. Green, or
/// amber for [amber] (few seats left).
///
/// The widget is [size], with the disc's centre in the middle, so a map
/// marker centred on the vehicle's position places it right.
class TroskyBusPin extends StatelessWidget {
  const TroskyBusPin({
    super.key,
    required this.seats,
    this.amber = false,
    this.heading,
    this.semanticsLabel,
  });

  /// Free seats, shown in the badge.
  final int seats;
  final bool amber;

  /// Degrees clockwise from north, or null when the vehicle sent none.
  final double? heading;
  final String? semanticsLabel;

  /// Room for the disc, its heading arrow and the badge.
  static const Size size = Size(60, 52);

  static const double _disc = 34;
  static const double _rim = 3;

  @override
  Widget build(BuildContext context) {
    final fill = amber ? TroskyColors.amber : TroskyColors.green;
    final label = seats > 99 ? '99+' : '$seats';
    final badgeWidth = label.length > 1 ? 22.0 : 18.0;
    final centre = Offset(size.width / 2, size.height / 2);
    return Semantics(
      // One node per pin, not merged with its neighbours on the map.
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (heading case final degrees?)
              Positioned.fill(
                child: Transform.rotate(
                  angle: degrees * math.pi / 180,
                  child: CustomPaint(painter: _HeadingArrow(fill, _disc / 2)),
                ),
              ),
            Positioned(
              left: centre.dx - _disc / 2,
              top: centre.dy - _disc / 2,
              width: _disc,
              height: _disc,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: TroskyColors.white,
                  shape: BoxShape.circle,
                  boxShadow: TroskyShadows.mapFab,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_rim),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: TroskyIcons.busLarge(
                        color: TroskyColors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: centre.dx + 8,
              top: centre.dy - 25,
              width: badgeWidth,
              height: 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(TroskyRadii.r8),
                  border: Border.all(color: TroskyColors.white, width: 1.5),
                ),
                child: CustomPaint(painter: _BadgeText(label, badgeWidth)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small rounded triangle just outside the disc's rim, at 12 o'clock;
/// the pin rotates it to the vehicle's heading.
class _HeadingArrow extends CustomPainter {
  _HeadingArrow(this.color, this.radius);

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final tip = c.dy - radius - 7;
    final base = c.dy - radius + 2;
    final path = Path()
      ..moveTo(c.dx, tip)
      ..lineTo(c.dx + 6, base)
      ..lineTo(c.dx - 6, base)
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = TroskyColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HeadingArrow old) =>
      old.color != color || old.radius != radius;
}

/// The seat count, white bold, centred in the badge.
class _BadgeText extends CustomPainter {
  _BadgeText(this.text, this.badgeWidth);

  final String text;
  final double badgeWidth;

  @override
  void paint(Canvas canvas, Size size) => paintSvgText(
    canvas,
    text,
    TroskyTypography.svgBody8Bold.copyWith(color: TroskyColors.white),
    Offset(size.width / 2, size.height / 2 + 3),
    anchor: SvgTextAnchor.middle,
  );

  @override
  bool shouldRepaint(_BadgeText old) => old.text != text;
}

/// How map tiles are drawn across the app (Home, driver, live tracking).
///
/// Raw OpenStreetMap tiles are loud: saturated roads, labels and land use
/// compete with our pins. Bolt, Uber and Yango all use a calm, light base
/// map so vehicles and the rider stand out. This mutes the tiles the same
/// way (65 % less colour, 8 % lighter), with no extra cost or data.
abstract final class TroskyMapStyle {
  static const ColorFilter mutedTiles = ColorFilter.matrix(<double>[
    0.44913, 0.42769, 0.04318, 0, 20.4, //
    0.12713, 0.74969, 0.04318, 0, 20.4, //
    0.12713, 0.42769, 0.36518, 0, 20.4, //
    0, 0, 0, 1, 0, //
  ]);

  /// Wrap the whole `TileLayer`: one filter for the layer is cheaper than
  /// one per tile while the map moves.
  static Widget muted(Widget tileLayer) =>
      ColorFiltered(colorFilter: mutedTiles, child: tileLayer);
}

/// The passenger's position: `AcraMap`'s overlay in Shared.tsx. A 7 px
/// green dot with a 3 px white centre, a 14 px halo at 25 %, and a 24 px
/// ring pulsing (`.anim-pulse`: scale 1 → 1.6, opacity 0.8 → 0.3, 2 s).
///
/// The browser scales the ring from the SVG's corner, so in the design it
/// drifts away from the dot; here it pulses around the dot as intended.
/// When the phone asks for fewer animations the ring stands still at the
/// SVG's own 15 %.
class TroskyLocationDot extends StatefulWidget {
  const TroskyLocationDot({super.key, this.semanticsLabel});

  final String? semanticsLabel;

  /// Room for the ring at its largest (24 × 1.6 px radius).
  static const Size size = Size(78, 78);

  @override
  State<TroskyLocationDot> createState() => _TroskyLocationDotState();
}

class _TroskyLocationDotState extends State<TroskyLocationDot>
    with SingleTickerProviderStateMixin {
  // One half of the keyframes (0% → 50%); reversing gives the other half.
  late final AnimationController _half = AnimationController(
    vsync: this,
    duration: TroskyMotion.pulseDuration ~/ 2,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _half,
    curve: TroskyMotion.easeInOut,
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _half
        ..stop()
        ..value = 0;
    } else if (!_half.isAnimating) {
      _half.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _half.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: widget.semanticsLabel,
      excludeSemantics: true,
      child: SizedBox.fromSize(
        size: TroskyLocationDot.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _t,
              builder: (context, child) {
                // `<circle r="24" opacity="0.15">` without its animation.
                if (_still) {
                  return Opacity(opacity: TroskyOpacity.o15, child: child);
                }
                final t = _t.value;
                final scale =
                    TroskyMotion.pulseScaleFrom +
                    (TroskyMotion.pulseScaleTo - TroskyMotion.pulseScaleFrom) *
                        t;
                final opacity =
                    TroskyMotion.pulseOpacityFrom +
                    (TroskyMotion.pulseOpacityTo -
                            TroskyMotion.pulseOpacityFrom) *
                        t;
                return Opacity(
                  opacity: opacity,
                  child: Transform.scale(scale: scale, child: child),
                );
              },
              child: const _Disc(diameter: 48, color: TroskyColors.green),
            ),
            const _Disc(diameter: 28, color: TroskyColors.greenA25),
            const _Disc(diameter: 14, color: TroskyColors.green),
            const _Disc(diameter: 6, color: TroskyColors.white),
          ],
        ),
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const _Disc({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: diameter,
    height: diameter,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A round button over a map, drawn at its design size with a 48 px touch
/// area around it.
class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.diameter,
    required this.decoration,
    required this.semanticsLabel,
    required this.onPressed,
    required this.child,
  });

  final double diameter;
  final BoxDecoration decoration;
  final String semanticsLabel;
  final VoidCallback? onPressed;
  final Widget child;

  static const double touchSize = 48;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticsLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: TroskyPressable(
        onTap: onPressed,
        child: SizedBox.square(
          dimension: touchSize,
          child: Center(
            child: Container(
              width: diameter,
              height: diameter,
              decoration: decoration,
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// "My location" on the Home map (P5): a 36 px white disc with the green
/// crosshair. Its touch area is 48 px, 6 px past the disc on every side.
class TroskyMyLocationButton extends StatelessWidget {
  const TroskyMyLocationButton({
    super.key,
    required this.semanticsLabel,
    required this.onPressed,
    this.following = true,
  });

  final String semanticsLabel;
  final VoidCallback? onPressed;

  /// Whether the map is keeping the rider in the middle: the icon is green
  /// then, grey once they moved the map away (tap to follow again).
  final bool following;

  @override
  Widget build(BuildContext context) {
    return _MapButton(
      diameter: 36,
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        shape: BoxShape.circle,
        boxShadow: TroskyShadows.mapFab,
      ),
      semanticsLabel: semanticsLabel,
      onPressed: onPressed,
      child: TroskyIcons.myLocation(
        color: following ? TroskyColors.green : TroskyColors.textSecondary,
      ),
    );
  }
}

/// The compass over a turned map: the my-location button's disc with a red
/// needle pointing north. Tapping it is meant to turn the map north again.
class TroskyCompassButton extends StatelessWidget {
  const TroskyCompassButton({
    super.key,
    required this.semanticsLabel,
    required this.onPressed,
    required this.rotation,
  });

  final String semanticsLabel;
  final VoidCallback? onPressed;

  /// How far the map is turned, in degrees clockwise: where north is.
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return _MapButton(
      diameter: 36,
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        shape: BoxShape.circle,
        boxShadow: TroskyShadows.mapFab,
      ),
      semanticsLabel: semanticsLabel,
      onPressed: onPressed,
      child: Transform.rotate(
        angle: rotation * math.pi / 180,
        child: TroskyIcons.compassNeedle(color: TroskyColors.textRed),
      ),
    );
  }
}

/// The SOS button on the Home map (P5): a 44 px red disc with a 2 px white
/// rim at 30 % and a red glow, "SOS" in Plus Jakarta Sans 10/800. Its touch
/// area is 48 px.
class TroskySosButton extends StatelessWidget {
  const TroskySosButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.onPressed,
  });

  /// "SOS".
  final String label;
  final String semanticsLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return _MapButton(
      diameter: 44,
      decoration: BoxDecoration(
        color: TroskyColors.red,
        shape: BoxShape.circle,
        border: Border.all(
          color: TroskyColors.whiteA30,
          width: TroskyBorders.w2,
        ),
        boxShadow: TroskyShadows.sosButton,
      ),
      semanticsLabel: semanticsLabel,
      onPressed: onPressed,
      child: Text(
        label,
        // Part of the drawing: it must fit the disc at any text size.
        textScaler: TextScaler.noScaling,
        style: TroskyTypography.heading10ExtraBold.copyWith(
          color: TroskyColors.white,
        ),
      ),
    );
  }
}
