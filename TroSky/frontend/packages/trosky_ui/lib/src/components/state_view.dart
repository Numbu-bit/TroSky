import 'package:flutter/material.dart';

import '../tokens/trosky_colors.dart';
import '../tokens/trosky_radii.dart';
import '../tokens/trosky_spacing.dart';
import '../tokens/trosky_typography.dart';
import 'booking_status.dart';
import 'home_components.dart';
import 'trosky_button.dart';

/// What a screen, or a tab of one, shows instead of its content: nothing
/// here yet, couldn't load, or offline.
///
/// Give it a [title], and where useful a [message], an [icon] and one
/// action. Screen readers announce the words when they appear. It scrolls
/// when it doesn't fit, so large text never overflows, and always accepts
/// a pull, so a `RefreshIndicator` around it works.
///
/// Inside a list or a card use [TroskyStateBlock] or [TroskyInlineError].
class TroskyStateView extends StatelessWidget {
  const TroskyStateView({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.actionVariant,
  });

  final String title;
  final String? message;

  /// A 36 px `TroskyIcons` glyph, drawn on the status tile.
  final Widget? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  /// Outline for "Retry"; primary when the action is the way forward
  /// ("Add contact").
  final TroskyButtonVariant? actionVariant;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0,
          minWidth: constraints.hasBoundedWidth ? constraints.maxWidth : 0,
        ),
        child: Center(
          child: TroskyStateBlock(
            title: title,
            message: message,
            icon: icon,
            actionLabel: actionLabel,
            onAction: onAction,
            actionKey: actionKey,
            actionVariant: actionVariant,
          ),
        ),
      ),
    ),
  );
}

/// [TroskyStateView]'s content at its own height, for a place that already
/// scrolls.
class TroskyStateBlock extends StatelessWidget {
  const TroskyStateBlock({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.actionVariant,
  });

  final String title;
  final String? message;
  final Widget? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final TroskyButtonVariant? actionVariant;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final message = this.message;
    final actionLabel = this.actionLabel;
    return Padding(
      padding: const EdgeInsets.all(TroskySpacing.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            TroskyStatusTile(icon: icon),
            const SizedBox(height: TroskySpacing.s20),
          ],
          Semantics(
            container: true,
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style:
                      (message == null
                              ? TroskyTypography.heading15Bold
                              : TroskyTypography.heading20Bold)
                          .copyWith(color: TroskyColors.textPrimary),
                ),
                if (message != null) ...[
                  const SizedBox(height: TroskySpacing.s8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: TroskySpacing.s20),
            TroskyButton(
              key: actionKey,
              label: actionLabel,
              variant: actionVariant ?? TroskyButtonVariant.outline,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// One part of a screen that didn't load, inside its card: what went wrong
/// and "Retry" on one row.
class TroskyInlineError extends StatelessWidget {
  const TroskyInlineError({
    super.key,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    this.dark = false,
    this.onWhite = false,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  /// On a navy or green card.
  final bool dark;

  /// On a card that stays white in the dark look too (decision 85).
  final bool onWhite;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: TroskyTypography.body14Regular.copyWith(
              color: onWhite
                  ? TroskyColors.textOnWhite
                  : dark
                  ? TroskyColors.whiteA85
                  : TroskyColors.textSecondary,
            ),
          ),
        ),
      ),
      const SizedBox(width: TroskySpacing.s8),
      TextButton(
        onPressed: onRetry,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: onWhite
              ? TroskyColors.green
              : dark
              ? TroskyColors.white
              : TroskyColors.textGreen,
          textStyle: TroskyTypography.body14Bold,
        ),
        child: Text(retryLabel),
      ),
    ],
  );
}

/// A list or form while it loads: [count] grey blocks of [itemHeight],
/// which screen readers read as one [label] ("Loading").
///
/// It takes its own height; a full screen puts it at the top of its body.
class TroskyLoadingBlocks extends StatelessWidget {
  const TroskyLoadingBlocks({
    super.key,
    required this.label,
    this.count = 3,
    this.itemHeight = 72,
    this.gap = TroskySpacing.s12,
    this.radius = TroskyRadii.r16,
    this.padding = EdgeInsets.zero,
    this.color,
  });

  final String label;
  final int count;
  final double itemHeight;
  final double gap;
  final double radius;
  final EdgeInsets padding;

  /// The border grey when null.
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    // Short screens clip the last block instead of overflowing.
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(height: gap),
            TroskySkeleton(
              width: double.infinity,
              height: itemHeight,
              radius: radius,
              color: color,
            ),
          ],
        ],
      ),
    ),
  );
}
