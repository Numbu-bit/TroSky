import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/seat_selection_args.dart';

/// Who rides on each of [seats] (decision 62): a name, which the driver
/// sees, and an optional phone. [passengers] are the names as they stand.
/// Null when closed without saving.
Future<Map<String, Rider>?> showRidersSheet(
  BuildContext context, {
  required List<TripSeatResponse> seats,
  required Map<String, Rider> riders,
  required List<PassengerInput> passengers,
}) => showModalBottomSheet<Map<String, Rider>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: TroskyColors.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(TroskyRadii.r24)),
  ),
  builder: (context) =>
      _RidersSheet(seats: seats, riders: riders, passengers: passengers),
);

class _RidersSheet extends StatefulWidget {
  const _RidersSheet({
    required this.seats,
    required this.riders,
    required this.passengers,
  });

  final List<TripSeatResponse> seats;
  final Map<String, Rider> riders;

  /// In seat order.
  final List<PassengerInput> passengers;

  @override
  State<_RidersSheet> createState() => _RidersSheetState();
}

class _RidersSheetState extends State<_RidersSheet> {
  late final List<(TextEditingController, TextEditingController)> _fields = [
    for (final passenger in widget.passengers)
      (
        TextEditingController(
          text: widget.riders[passenger.seatId]?.name ?? '',
        ),
        TextEditingController(
          text: widget.riders[passenger.seatId]?.phone ?? '',
        ),
      ),
  ];
  bool _tried = false;

  @override
  void dispose() {
    for (final (name, phone) in _fields) {
      name.dispose();
      phone.dispose();
    }
    super.dispose();
  }

  static bool _nameOk(String name) => name.isEmpty || name.length >= 2;

  static bool _phoneOk(String phone) =>
      phone.isEmpty || tryNormalizePhoneNumber(phone) != null;

  void _save() {
    final riders = <String, Rider>{};
    for (final (i, (nameField, phoneField)) in _fields.indexed) {
      final name = nameField.text.trim();
      final phone = phoneField.text.trim();
      if (!_nameOk(name) || !_phoneOk(phone) || _needsName(name, phone)) {
        setState(() => _tried = true);
        return;
      }
      riders[widget.passengers[i].seatId] = Rider(
        name: name,
        phone: tryNormalizePhoneNumber(phone),
      );
    }
    Navigator.of(context).pop(riders);
  }

  /// A phone alone would go nowhere.
  static bool _needsName(String name, String phone) =>
      name.isEmpty && phone.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          TroskySpacing.s12,
          TroskySpacing.s20,
          TroskySpacing.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s16),
            Semantics(
              header: true,
              child: Text(
                l10n.ridersTitle,
                style: TroskyTypography.heading22ExtraBold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s6),
            Text(
              l10n.ridersBody,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            for (final (i, passenger) in widget.passengers.indexed)
              ..._rider(l10n, i, passenger),
            const SizedBox(height: TroskySpacing.s20),
            TroskyButton(
              label: l10n.ridersSave,
              variant: TroskyButtonVariant.primary,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _rider(AppLocalizations l10n, int i, PassengerInput passenger) {
    final (nameField, phoneField) = _fields[i];
    final name = nameField.text.trim();
    final phone = phoneField.text.trim();
    final seat = widget.seats
        .firstWhere((s) => s.id == passenger.seatId)
        .seatNumber;
    return [
      const SizedBox(height: TroskySpacing.s16),
      SectionLabel(l10n.ridersSeat(seat)),
      const SizedBox(height: TroskySpacing.s8),
      TroskyInputField(
        key: ValueKey('rider-name-$seat'),
        controller: nameField,
        label: l10n.ridersNameLabel(seat),
        // Left empty, this is who the booking names.
        hintText: widget.riders[passenger.seatId]?.name.isEmpty ?? true
            ? passenger.fullName
            : l10n.ridersNameHint,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(200)],
        errorText: _tried && (!_nameOk(name) || _needsName(name, phone))
            ? l10n.ridersNameError
            : null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: TroskySpacing.s8),
      TroskyInputField(
        key: ValueKey('rider-phone-$seat'),
        controller: phoneField,
        label: l10n.ridersPhoneLabel(seat),
        hintText: l10n.ridersPhoneHint,
        keyboardType: TextInputType.phone,
        inputFormatters: [LengthLimitingTextInputFormatter(20)],
        errorText: _tried && !_phoneOk(phone) ? l10n.errorPhoneInvalid : null,
        onChanged: (_) => setState(() {}),
      ),
    ];
  }
}
