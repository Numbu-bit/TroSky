import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import 'driver_map.dart';

/// A driver screen's map with its cards in a panel over it, as on the
/// passenger's Home (P5): drag the panel down for a bigger map, up for
/// more of the cards. The map always fills what the panel leaves free.
class DriverMapPanel extends StatefulWidget {
  const DriverMapPanel({
    super.key,
    this.overlay,
    this.corner,
    this.onRefresh,
    this.minRestHeight = 0,
    required this.child,
  });

  /// Over the map, just above the panel: see [DriverMap].
  final Widget? overlay;
  final Widget? corner;

  /// Pulling the panel down past its lowest point.
  final RefreshCallback? onRefresh;

  /// The panel opens at least this tall (at normal text size), for a
  /// screen whose buttons must show at once.
  final double minRestHeight;

  /// The cards.
  final Widget child;

  /// How much of the screen the panel covers when it opens, and at its
  /// lowest and highest.
  static const double rest = 0.5;
  static const double lowest = 0.2;
  static const double highest = 0.92;

  /// The map is never drawn lower than this; the panel covers it instead.
  static const double minMapHeight = 220;

  /// How far the panel reaches over the map, behind its round corners.
  static const double overlap = TroskyRadii.r20;

  @override
  State<DriverMapPanel> createState() => _DriverMapPanelState();
}

class _DriverMapPanelState extends State<DriverMapPanel> {
  final DraggableScrollableController _panel = DraggableScrollableController();

  /// The panel's share of the screen once it has moved; null before.
  final ValueNotifier<double?> _share = ValueNotifier(null);

  /// Kept while the size stays the same: the sheet takes a new list for a
  /// change and lets go of the finger dragging it, on every rebuild (once a
  /// second under a request's countdown).
  List<double> _snapSizes = const [DriverMapPanel.rest];

  @override
  void initState() {
    super.initState();
    _panel.addListener(() {
      if (!_panel.isAttached) return;
      final share = _panel.size;
      // The controller can fire during layout, when the map can't rebuild.
      scheduleMicrotask(() {
        if (mounted) _share.value = share;
      });
    });
  }

  @override
  void dispose() {
    _panel.dispose();
    _share.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = constraints.maxHeight;
      if (height <= 0) return const SizedBox.shrink();
      final needed = MediaQuery.textScalerOf(
        context,
      ).scale(widget.minRestHeight);
      final rest = math.max(
        DriverMapPanel.rest,
        math.min(needed / height, DriverMapPanel.highest - 0.01),
      );
      if (_snapSizes.single != rest) _snapSizes = [rest];
      return Stack(
        children: [
          ValueListenableBuilder(
            valueListenable: _share,
            builder: (context, share, _) {
              final free =
                  height * (1 - (share ?? rest)) + DriverMapPanel.overlap;
              return Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: math.min(
                  height,
                  math.max(free, DriverMapPanel.minMapHeight),
                ),
                child: DriverMap(
                  overlay: widget.overlay,
                  corner: widget.corner,
                ),
              );
            },
          ),
          DraggableScrollableSheet(
            controller: _panel,
            initialChildSize: rest,
            minChildSize: DriverMapPanel.lowest,
            maxChildSize: DriverMapPanel.highest,
            snap: true,
            snapSizes: _snapSizes,
            builder: (context, scroll) => _Panel(
              scroll: scroll,
              onRefresh: widget.onRefresh,
              child: widget.child,
            ),
          ),
        ],
      );
    },
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.scroll,
    required this.onRefresh,
    required this.child,
  });

  final ScrollController scroll;
  final RefreshCallback? onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final list = SingleChildScrollView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Scrolls with the cards, so dragging the handle moves the panel.
          const Padding(
            padding: EdgeInsets.only(top: TroskySpacing.s12),
            child: TroskySheetHandle(),
          ),
          child,
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TroskyColors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r20),
        ),
        boxShadow: TroskyShadows.bottomSheet,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r20),
        ),
        child: switch (onRefresh) {
          final onRefresh? => RefreshIndicator(
            color: TroskyColors.green,
            onRefresh: onRefresh,
            child: list,
          ),
          null => list,
        },
      ),
    );
  }
}
