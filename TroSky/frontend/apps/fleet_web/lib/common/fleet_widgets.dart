import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';

/// A:Overview's `Card`: white, radius 20, the admin card shadow.
class FleetCard extends StatelessWidget {
  const FleetCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: TroskySpacing.s20,
      vertical: TroskySpacing.s18,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      borderRadius: BorderRadius.circular(TroskyRadii.r20),
      boxShadow: TroskyShadows.adminCard,
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A page's title and the line under it (A:Overview, A:Fleet), with an
/// optional action on the right.
class FleetPageTitle extends StatelessWidget {
  const FleetPageTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  /// A back link above the title, on a detail page.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?leading,
        Semantics(
          header: true,
          child: Text(
            title,
            style: TroskyTypography.heading26ExtraBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
      ],
    );
    final action = this.action;
    if (action == null) return text;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: TroskySpacing.s16,
      runSpacing: TroskySpacing.s12,
      children: [text, action],
    );
  }
}

/// A card's heading (A:Overview "Top Routes Today").
class FleetCardTitle extends StatelessWidget {
  const FleetCardTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: TroskyTypography.heading15Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// The green button of A:Fleet ("Export CSV"): radius 12, 13/600 white,
/// at least 48 tall.
class FleetActionButton extends StatelessWidget {
  const FleetActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null && !loading,
    child: FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: TroskyColors.green,
        foregroundColor: TroskyColors.white,
        disabledBackgroundColor: TroskyColors.green.withValues(
          alpha: TroskyOpacity.disabled,
        ),
        disabledForegroundColor: TroskyColors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
        ),
        textStyle: TroskyTypography.body13SemiBold,
      ),
      child: loading
          ? const SizedBox.square(
              dimension: TroskySpacing.s18,
              child: CircularProgressIndicator(
                strokeWidth: TroskyBorders.w2,
                color: TroskyColors.white,
              ),
            )
          : Text(label),
    ),
  );
}

/// A text button in green, 48 tall: "Retry", "Remove", "Back".
class FleetTextButton extends StatelessWidget {
  const FleetTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = TroskyColors.greenDark,
    this.spoken,
  });

  final String label;

  /// What a screen reader says instead, when [label] alone is unclear.
  final String? spoken;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size(48, 48),
      textStyle: TroskyTypography.body13SemiBold,
    ),
    child: Text(label, semanticsLabel: spoken),
  );
}

/// Loading: grey bars where the rows will be.
class FleetLoadingRows extends StatelessWidget {
  const FleetLoadingRows({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).loading,
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: TroskySpacing.s10),
            child: TroskySkeleton(width: double.infinity, height: 20),
          ),
      ],
    ),
  );
}

/// Empty or error: a message and, for an error, Retry.
class FleetMessage extends StatelessWidget {
  const FleetMessage({
    super.key,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TroskyTypography.body14SemiBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: TroskySpacing.s4),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: TroskySpacing.s8),
            FleetTextButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    ),
  );
}

/// One table: A:Fleet's header row (11/600, +0.04em, grey) and rows with a
/// line under each. On a narrow window it scrolls sideways. A long table
/// shows [pageSize] rows, then "Show more".
class FleetTable extends StatefulWidget {
  const FleetTable({
    super.key,
    required this.columns,
    required this.rows,
    this.flex,
    this.onRowTap,
    this.rowLabels,
  });

  final List<String> columns;
  final List<List<Widget>> rows;

  /// Each column's share of the width; equal when null.
  final List<int>? flex;

  /// Opens a row; null for rows that open nothing.
  final void Function(int index)? onRowTap;

  /// What a screen reader says for each tappable row.
  final List<String>? rowLabels;

  static const double _minWidth = 640;
  static const int pageSize = 50;

  @override
  State<FleetTable> createState() => _FleetTableState();
}

class _FleetTableState extends State<FleetTable> {
  int _shown = FleetTable.pageSize;

  @override
  Widget build(BuildContext context) {
    Widget line(List<Widget> cells, {required bool header}) => Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: EdgeInsets.only(
        top: header ? 0 : TroskySpacing.s12,
        bottom: header ? TroskySpacing.s10 : TroskySpacing.s12,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: TroskyColors.border)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: widget.flex?[i] ?? 1,
              child: Padding(
                padding: const EdgeInsets.only(right: TroskySpacing.s20),
                child: Align(alignment: Alignment.centerLeft, child: cells[i]),
              ),
            ),
        ],
      ),
    );

    final header = line([
      for (final c in widget.columns)
        Text(
          c.toUpperCase(),
          style: TroskyTypography.body11SemiBoldLs4.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
    ], header: true);

    final rows = math.min(_shown, widget.rows.length);
    final left = widget.rows.length - rows;
    final table = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: header),
        for (var i = 0; i < rows; i++)
          if (widget.onRowTap == null)
            line(widget.rows[i], header: false)
          else
            Semantics(
              button: true,
              label: widget.rowLabels?[i],
              excludeSemantics: widget.rowLabels != null,
              child: InkWell(
                onTap: () => widget.onRowTap!(i),
                child: line(widget.rows[i], header: false),
              ),
            ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth >= FleetTable._minWidth
              ? table
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: FleetTable._minWidth, child: table),
                ),
        ),
        if (left > 0)
          FleetTextButton(
            label: AppLocalizations.of(context).showMore(left),
            onPressed: () => setState(() => _shown += FleetTable.pageSize),
          ),
      ],
    );
  }
}

/// A cell's text: 13, ink or grey.
class FleetCell extends StatelessWidget {
  const FleetCell(
    this.text, {
    super.key,
    this.strong = false,
    this.muted = false,
  });

  final String text;
  final bool strong;
  final bool muted;

  @override
  Widget build(BuildContext context) => Text(
    text,
    overflow: TextOverflow.ellipsis,
    maxLines: 2,
    style:
        (strong ? TroskyTypography.body13Bold : TroskyTypography.body13Regular)
            .copyWith(
              color: strong
                  ? TroskyColors.iconNavy
                  : muted
                  ? TroskyColors.textSecondary
                  : TroskyColors.textPrimary,
            ),
  );
}

/// Something to know before going on, on a pale amber ground.
class FleetNote extends StatelessWidget {
  const FleetNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(TroskySpacing.s14),
    decoration: BoxDecoration(
      color: TroskyColors.amberA10,
      borderRadius: BorderRadius.circular(TroskyRadii.r12),
    ),
    child: Text(
      text,
      style: TroskyTypography.body13Medium.copyWith(color: TroskyColors.ink),
    ),
  );
}
