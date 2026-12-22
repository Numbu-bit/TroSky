import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/fleet_dropdown.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';

/// F-07, the seat layout: rows and columns, and in each place a seat of a
/// kind or none. Seats are numbered across each row, front to back, as
/// passengers see them on Seat Selection (P7).
Future<void> showSeatLayoutEditor(
  BuildContext context, {
  required VehicleResponse vehicle,
  SeatLayoutResponse? layout,
}) => showDialog<void>(
  context: context,
  builder: (_) => SeatLayoutEditor(vehicle: vehicle, layout: layout),
);

/// The places of a layout: (row, column) → the seat's kind. A place that
/// isn't in it has no seat.
typedef SeatPlaces = Map<(int, int), SeatType>;

/// The places of [layout], or a first guess for [capacity]: three across
/// (four in a bus), filled front to back.
@visibleForTesting
({int rows, int columns, SeatPlaces places}) startingPlaces({
  required int capacity,
  required VehicleType type,
  SeatLayoutResponse? layout,
}) {
  if (layout != null) {
    return (
      rows: layout.rows,
      columns: layout.columns,
      places: {
        for (final s in layout.seats)
          if (s.isActive) (s.rowNumber, s.columnNumber): s.seatType,
      },
    );
  }
  final columns = type == VehicleType.bus ? 4 : 3;
  final rows = ((capacity / columns).ceil()).clamp(1, SeatLayoutEditor.maxRows);
  final places = <(int, int), SeatType>{};
  for (var r = 1; r <= rows; r++) {
    for (var c = 1; c <= columns; c++) {
      if (places.length == capacity) break;
      places[(r, c)] = c == 1 || c == columns
          ? SeatType.window
          : SeatType.standard;
    }
  }
  return (rows: rows, columns: columns, places: places);
}

/// The seats to send, numbered across each row, front to back.
@visibleForTesting
List<SeatInput> seatsFrom(
  SeatPlaces places, {
  required int rows,
  required int columns,
}) {
  final seats = <SeatInput>[];
  for (var r = 1; r <= rows; r++) {
    for (var c = 1; c <= columns; c++) {
      final type = places[(r, c)];
      if (type == null) continue;
      seats.add(
        SeatInput(
          seatNumber: '${seats.length + 1}',
          rowNumber: r,
          columnNumber: c,
          seatType: type,
        ),
      );
    }
  }
  return seats;
}

class SeatLayoutEditor extends ConsumerStatefulWidget {
  const SeatLayoutEditor({super.key, required this.vehicle, this.layout});

  final VehicleResponse vehicle;
  final SeatLayoutResponse? layout;

  static const int maxRows = 20;
  static const int maxColumns = 6;

  @override
  ConsumerState<SeatLayoutEditor> createState() => _SeatLayoutEditorState();
}

class _SeatLayoutEditorState extends ConsumerState<SeatLayoutEditor> {
  late int _rows;
  late int _columns;
  late SeatPlaces _places;
  late final TextEditingController _name;

  /// What a tap puts in a place; null takes the seat out.
  SeatType? _brush = SeatType.standard;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final start = startingPlaces(
      capacity: widget.vehicle.capacity,
      type: widget.vehicle.vehicleType,
      layout: widget.layout,
    );
    _rows = start.rows;
    _columns = start.columns;
    _places = Map.of(start.places);
    _name = TextEditingController(text: widget.layout?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  List<SeatInput> get _seats =>
      seatsFrom(_places, rows: _rows, columns: _columns);

  void _resize({int? rows, int? columns}) => setState(() {
    _rows = rows ?? _rows;
    _columns = columns ?? _columns;
    _places.removeWhere((place, _) => place.$1 > _rows || place.$2 > _columns);
  });

  void _paint(int row, int column) => setState(() {
    final brush = _brush;
    if (brush == null) {
      _places.remove((row, column));
    } else {
      _places[(row, column)] = brush;
    }
    _error = null;
  });

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final seats = _seats;
    if (seats.isEmpty) {
      setState(() => _error = l10n.seatsNone);
      return;
    }
    if (seats.length > widget.vehicle.capacity) {
      setState(() => _error = l10n.errorSeatsOverCapacity);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final name = _name.text.trim();
    final result = await ref
        .read(fleetRepositoryProvider)
        .setSeatLayout(
          widget.vehicle.id,
          SeatLayoutRequest(
            name: name.isEmpty ? null : name,
            rows: _rows,
            columns: _columns,
            seats: seats,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(
          TelemetryEvent('fleet_seat_layout_saved', {'seats': seats.length}),
        );
        ref.invalidate(seatLayoutProvider(widget.vehicle.id));
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_seat_layout_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          // Seats that passengers booked can't be replaced.
          _error = failure is ServerFailure && widget.layout != null
              ? l10n.seatsEditRefused
              : failureCopy(l10n, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = _seats.length;
    final over = count > widget.vehicle.capacity;
    return FleetDialog(
      title: l10n.seatsEditTitle(widget.vehicle.registrationNumber),
      actionLabel: l10n.save,
      busy: _busy,
      onAction: _submit,
      children: [
        if (widget.layout != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
            child: FleetNote(l10n.seatsEditNote),
          ),
        FleetField(
          label: l10n.seatsName,
          field: FleetInput(
            controller: _name,
            label: l10n.seatsName,
            hint: l10n.seatsNameHint,
            helper: l10n.optional,
            max: 100,
            enabled: !_busy,
          ),
        ),
        Row(
          children: [
            Expanded(
              child: FleetField(
                label: l10n.seatsRows,
                field: FleetDropdown<int>(
                  label: l10n.seatsRows,
                  value: _rows,
                  items: [
                    for (var i = 1; i <= SeatLayoutEditor.maxRows; i++) i,
                  ],
                  itemLabel: (i) => '$i',
                  onChanged: _busy ? null : (i) => _resize(rows: i),
                ),
              ),
            ),
            const SizedBox(width: TroskySpacing.s12),
            Expanded(
              child: FleetField(
                label: l10n.seatsColumns,
                field: FleetDropdown<int>(
                  label: l10n.seatsColumns,
                  value: _columns,
                  items: [
                    for (var i = 1; i <= SeatLayoutEditor.maxColumns; i++) i,
                  ],
                  itemLabel: (i) => '$i',
                  onChanged: _busy ? null : (i) => _resize(columns: i),
                ),
              ),
            ),
          ],
        ),
        SectionLabel(l10n.seatsBrush.toUpperCase()),
        const SizedBox(height: TroskySpacing.s8),
        Wrap(
          spacing: TroskySpacing.s8,
          runSpacing: TroskySpacing.s8,
          children: [
            for (final brush in [...SeatType.values, null])
              _BrushChip(
                label: brush == null
                    ? l10n.seatNone
                    : seatTypeLabel(l10n, brush),
                selected: _brush == brush,
                onTap: _busy ? null : () => setState(() => _brush = brush),
              ),
          ],
        ),
        const SizedBox(height: TroskySpacing.s16),
        Text(
          l10n.seatsCount(count, widget.vehicle.capacity),
          style: TroskyTypography.body13SemiBold.copyWith(
            color: over
                ? TroskyColors.textRedOnTint
                : TroskyColors.textSecondary,
          ),
        ),
        const SizedBox(height: TroskySpacing.s12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _Grid(
            plate: widget.vehicle.registrationNumber,
            rows: _rows,
            columns: _columns,
            places: _places,
            onTap: _busy ? null : _paint,
          ),
        ),
        const SizedBox(height: TroskySpacing.s16),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }
}

/// A choice of what a tap puts in a place: a pill, green when chosen.
class _BrushChip extends StatelessWidget {
  const _BrushChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TroskyRadii.full),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? TroskyColors.greenA12 : TroskyColors.surface,
              borderRadius: BorderRadius.circular(TroskyRadii.full),
              border: Border.all(
                color: selected ? TroskyColors.green : TroskyColors.border,
                width: TroskyBorders.w1p5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s14,
                vertical: TroskySpacing.s6,
              ),
              child: Text(
                label,
                style: TroskyTypography.body13SemiBold.copyWith(
                  color: selected
                      ? TroskyColors.textGreenOnTint
                      : TroskyColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The places, front row first: P7's seats with their number, the kind
/// under each, and an empty outline where there is no seat.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.plate,
    required this.rows,
    required this.columns,
    required this.places,
    required this.onTap,
  });

  final String plate;
  final int rows;
  final int columns;
  final SeatPlaces places;
  final void Function(int row, int column)? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final numbers = {
      for (final s in seatsFrom(places, rows: rows, columns: columns))
        (s.rowNumber, s.columnNumber): s.seatNumber,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // P7's cab: the front of the vehicle is at the top.
        Padding(
          padding: const EdgeInsets.only(bottom: TroskySpacing.s8),
          child: TroskyVehicleCab(plate: plate),
        ),
        for (var r = 1; r <= rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var c = 1; c <= columns; c++)
                  Padding(
                    padding: const EdgeInsets.only(right: TroskySpacing.s8),
                    child: _Place(
                      type: places[(r, c)],
                      number: numbers[(r, c)],
                      label: places[(r, c)] == null
                          ? l10n.placeEmpty(r, c)
                          : l10n.placeSeat(
                              numbers[(r, c)]!,
                              seatTypeLabel(l10n, places[(r, c)]!),
                              r,
                              c,
                            ),
                      onTap: onTap == null ? null : () => onTap!(r, c),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.type,
    required this.number,
    required this.label,
    required this.onTap,
  });

  final SeatType? type;
  final String? number;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = this.type;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (type == null)
          Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            onTap: onTap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                width: TroskySeat.size.width,
                height: TroskySeat.size.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(TroskyRadii.r12),
                  border: Border.all(
                    color: TroskyColors.border,
                    width: TroskyBorders.w2,
                  ),
                ),
              ),
            ),
          )
        else
          TroskySeat(
            number: number!,
            state: TroskySeatState.available,
            semanticsLabel: label,
            onPressed: onTap,
          ),
        const SizedBox(height: TroskySpacing.s2),
        SizedBox(
          width: TroskySeat.size.width,
          child: ExcludeSemantics(
            child: Text(
              type == null || type == SeatType.standard
                  ? ''
                  : seatTypeLabel(l10n, type),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TroskyTypography.body11SemiBold.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
