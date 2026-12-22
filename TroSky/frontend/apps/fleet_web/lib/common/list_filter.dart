import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../l10n/app_localizations.dart';
import 'fleet_dropdown.dart';
import 'form_frame.dart';
import 'status_copy.dart';

/// Whether every word of [query] is somewhere in [fields]. Spaces and
/// dashes in a number don't matter: "gr4821" finds "GR 4821-22", and
/// "024 123" finds "+23324123…".
bool matchesQuery(String query, Iterable<String?> fields) {
  String squash(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s\-]'), '');
  final text = fields.nonNulls.map(squash).join('\n');
  final whole = squash(query);
  if (whole.isEmpty) return true;
  bool has(String word) =>
      text.contains(word) ||
      // 024… as typed, +23324… as stored.
      (word.length > 2 &&
          word.startsWith('0') &&
          text.contains('+233${word.substring(1)}'));
  return has(whole) ||
      query.trim().split(RegExp(r'\s+')).map(squash).every(has);
}

/// A search field and a status choice above a table.
class ListFilter extends StatelessWidget {
  const ListFilter({
    super.key,
    required this.controller,
    required this.label,
    required this.status,
    required this.onQuery,
    required this.onStatus,
  });

  final TextEditingController controller;
  final String label;
  final ApprovalStatus? status;
  final ValueChanged<String> onQuery;
  final ValueChanged<ApprovalStatus?> onStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = FleetInput(
      controller: controller,
      label: label,
      hint: label,
      max: 100,
      onChanged: onQuery,
      onSubmitted: onQuery,
    );
    final filter = FleetDropdown<ApprovalStatus?>(
      label: l10n.filterStatus,
      value: status,
      items: const [null, ...ApprovalStatus.values],
      itemLabel: (s) => s == null ? l10n.filterAll : approvalLabel(l10n, s),
      onChanged: onStatus,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth >= FleetLayout.filterRowFrom
            ? Row(
                children: [
                  Expanded(flex: 2, child: search),
                  const SizedBox(width: TroskySpacing.s12),
                  Expanded(child: filter),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  search,
                  const SizedBox(height: TroskySpacing.s12),
                  filter,
                ],
              ),
      ),
    );
  }
}
