// Keeps the screen on while a QR code is shown (decision 55): the driver's
// boarding code and the passenger's ticket must not dim or lock while
// someone scans or reads them.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Turns the phone's "keep the screen on" flag on or off. A seam for tests.
final keepScreenOnProvider = Provider<Future<void> Function(bool on)>(
  (ref) => (on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } on Object {
      // Best effort: the screen just dims as usual.
    }
  },
);

/// Keeps the screen on while [child] is mounted. Nested ones are counted,
/// so the screen stays on until the last one goes.
class TroskyKeepAwake extends ConsumerStatefulWidget {
  const TroskyKeepAwake({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TroskyKeepAwake> createState() => _TroskyKeepAwakeState();
}

int _holders = 0;

class _TroskyKeepAwakeState extends ConsumerState<TroskyKeepAwake> {
  late final Future<void> Function(bool on) _set;

  @override
  void initState() {
    super.initState();
    _set = ref.read(keepScreenOnProvider);
    if (_holders++ == 0) unawaited(_set(true));
  }

  @override
  void dispose() {
    if (--_holders == 0) unawaited(_set(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
