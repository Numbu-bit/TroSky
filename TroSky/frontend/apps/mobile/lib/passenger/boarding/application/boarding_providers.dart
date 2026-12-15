// Boarding by scanning the driver's QR (decision 34): the flag and the
// camera, behind providers so tests can swap them.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// `BOARD_BY_SCAN_ENABLED`: "Scan to board" on Booking details. Off unless
/// the build turns it on. **Kill-switch:** build without it (or `false`);
/// the button goes and the route sends anyone back to Trips. Needs the
/// backend's `POST /bookings/{id}/board`.
const bool boardByScanEnabled = bool.fromEnvironment('BOARD_BY_SCAN_ENABLED');

final boardByScanEnabledProvider = Provider<bool>((ref) => boardByScanEnabled);

/// Builds the camera view that calls `onCode` with each QR it reads, and
/// `onCameraRefused` when the camera can't be used.
typedef BoardingScannerBuilder =
    Widget Function({
      required ValueChanged<String> onCode,
      required VoidCallback onCameraRefused,
    });

/// The phone's camera through mobile_scanner. Tests put a fake here.
final boardingScannerProvider = Provider<BoardingScannerBuilder>(
  (ref) =>
      ({required onCode, required onCameraRefused}) =>
          _CameraScanner(onCode: onCode, onCameraRefused: onCameraRefused),
);

class _CameraScanner extends StatefulWidget {
  const _CameraScanner({required this.onCode, required this.onCameraRefused});

  final ValueChanged<String> onCode;
  final VoidCallback onCameraRefused;

  @override
  State<_CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<_CameraScanner> {
  // QR codes only, and the same code at most every 2 s: the passenger
  // holds the phone still while the app boards them.
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
    detectionTimeoutMs: 2000,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    onDetect: (capture) {
      for (final code in capture.barcodes) {
        final value = code.rawValue;
        if (value != null && value.isNotEmpty) {
          widget.onCode(value);
          return;
        }
      }
    },
    errorBuilder: (context, error) {
      if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => widget.onCameraRefused(),
        );
      }
      return const SizedBox.expand();
    },
  );
}
