import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';

/// A choice in a form, drawn like [TroskyInputField]: the same 54 px white
/// box, border, radius and shadow.
class FleetDropdown<T> extends StatelessWidget {
  const FleetDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  /// What a screen reader says for the field.
  final String label;
  final T value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: Container(
      constraints: const BoxConstraints(minHeight: FleetLayout.fieldHeight),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
        border: Border.all(
          color: TroskyColors.border,
          width: TroskyBorders.w1p5,
        ),
        boxShadow: TroskyShadows.input,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s16),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            itemHeight: 48,
            borderRadius: BorderRadius.circular(TroskyRadii.r12),
            dropdownColor: TroskyColors.surface,
            icon: TroskyIcons.chevronDown(color: TroskyColors.textSecondary),
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textPrimary,
            ),
            onChanged: onChanged == null
                ? null
                // null is one of the items when T is nullable.
                : (next) => onChanged!(next as T),
            items: [
              for (final item in items)
                DropdownMenuItem(value: item, child: Text(itemLabel(item))),
            ],
          ),
        ),
      ),
    ),
  );
}
