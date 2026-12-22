import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';
import 'telemetry.dart';

/// What fingers do on every map in the app: drag to move, pinch or
/// double-tap to zoom, twist with two fingers to turn.
const int mapGestures =
    InteractiveFlag.drag |
    InteractiveFlag.pinchZoom |
    InteractiveFlag.pinchMove |
    InteractiveFlag.doubleTapZoom |
    InteractiveFlag.rotate;

/// Whether a finger moved, zoomed or turned the map: it should then stop
/// going back to where the person is.
bool movedByHand(MapEvent event) => switch (event.source) {
  MapEventSource.dragStart ||
  MapEventSource.onDrag ||
  MapEventSource.multiFingerGestureStart ||
  MapEventSource.onMultiFinger ||
  MapEventSource.doubleTap ||
  MapEventSource.doubleTapZoomAnimationController => true,
  _ => false,
};

/// The compass over a map: nothing while north is up, a needle pointing
/// north once the map is turned. A tap turns the map north again.
///
/// A twist of less than [straightenBelow] is a slip while zooming, so the
/// map goes back by itself.
class MapCompass extends ConsumerStatefulWidget {
  const MapCompass({
    super.key,
    required this.controller,
    required this.map,
    this.pivot = Offset.zero,
  });

  final MapController controller;

  /// Which map, for analytics: home, tracking or driver.
  final String map;

  /// What the map turns around, from its middle: for a screen that frames
  /// things off the middle, so facing north keeps them in view.
  final Offset pivot;

  static const double straightenBelow = 8;

  @override
  ConsumerState<MapCompass> createState() => _MapCompassState();
}

class _MapCompassState extends ConsumerState<MapCompass>
    with SingleTickerProviderStateMixin {
  late final StreamSubscription<MapEvent> _events;
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: TroskyMotion.transition250,
  )..addListener(_onTurn);

  /// How far the map is turned, from -180 to 180.
  double _rotation = 0;

  /// [_rotation] when the way back north began.
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _turn; // Made now: dispose can't.
    _events = widget.controller.mapEventStream.listen(_onEvent);
  }

  @override
  void dispose() {
    unawaited(_events.cancel());
    _turn.dispose();
    super.dispose();
  }

  void _onEvent(MapEvent event) {
    // Fingers on the map again: they decide.
    if (event is MapEventRotateStart) _turn.stop();
    final rotation = (event.camera.rotation + 180) % 360 - 180;
    if (rotation != _rotation) setState(() => _rotation = rotation);
    if (event is MapEventRotateEnd &&
        rotation != 0 &&
        rotation.abs() < MapCompass.straightenBelow) {
      _faceNorth();
    }
  }

  void _onTurn() =>
      _turnTo(_from * (1 - Curves.easeInOut.transform(_turn.value)));

  void _turnTo(double degrees) =>
      widget.controller.rotateAroundPoint(degrees, offset: widget.pivot);

  void _faceNorth() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _turnTo(0);
      return;
    }
    _from = _rotation;
    unawaited(_turn.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    if (_rotation == 0) return const SizedBox.shrink();
    return TroskyCompassButton(
      semanticsLabel: AppLocalizations.of(context).mapFaceNorth,
      rotation: _rotation,
      onPressed: () {
        ref
            .read(telemetryProvider)
            .emit(TelemetryEvent('map_north_tapped', {'map': widget.map}));
        _faceNorth();
      },
    );
  }
}
