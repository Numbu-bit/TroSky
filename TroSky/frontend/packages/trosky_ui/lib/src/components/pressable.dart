import 'package:flutter/widgets.dart';

import '../tokens/trosky_motion.dart';
import '../tokens/trosky_opacity.dart';

/// A tappable card, row, pill or icon that dims while it is pressed
/// (decision 84). Use it in place of a bare GestureDetector; buttons use
/// `TroskyButton`, which has its own pressed look.
///
/// It dims at once and fades back, so a quick tap shows too. With reduce
/// motion on it still dims, without the fade.
class TroskyPressable extends StatefulWidget {
  const TroskyPressable({super.key, required this.onTap, required this.child});

  /// Null when there is nothing to tap: no dimming either.
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<TroskyPressable> createState() => _TroskyPressableState();
}

class _TroskyPressableState extends State<TroskyPressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: TroskyMotion.transition200,
  );
  late final Animation<double> _opacity = _press.drive(
    Tween<double>(begin: 1, end: TroskyOpacity.o70),
  );

  // Read here, not in _release: a tap can be cancelled as the widget goes.
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
  }

  void _release() {
    if (_still) {
      _press.value = 0;
    } else {
      _press.reverse();
    }
  }

  @override
  void didUpdateWidget(TroskyPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Without a tap handler no release arrives.
    if (widget.onTap == null) _press.value = 0;
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _press.value = 1 : null,
      onTapUp: enabled ? (_) => _release() : null,
      onTapCancel: enabled ? _release : null,
      onTap: widget.onTap,
      child: FadeTransition(opacity: _opacity, child: widget.child),
    );
  }
}
