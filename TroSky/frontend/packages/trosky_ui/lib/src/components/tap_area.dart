import 'package:flutter/widgets.dart';

/// Gives a control smaller than 48 px room around it so it is easy to hit
/// (decision 81). Put it inside the control's GestureDetector: the drawing
/// keeps its size, centred in the larger area.
class TroskyTapArea extends StatelessWidget {
  const TroskyTapArea({super.key, required this.child});

  /// The smallest comfortable touch target, in logical pixels.
  static const double min = 48;

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: min, minHeight: min),
    child: Center(widthFactor: 1, heightFactor: 1, child: child),
  );
}
