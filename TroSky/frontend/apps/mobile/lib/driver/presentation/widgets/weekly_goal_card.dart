import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/amount_input.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../application/driver_money_providers.dart';
import '../../application/weekly_goal.dart';
import 'driver_widgets.dart';

/// This week's earnings against the driver's own goal (decision 69).
class WeeklyGoalCard extends ConsumerWidget {
  const WeeklyGoalCard({super.key, required this.earned});

  /// This week's total as the server sends it; null while unknown.
  final String? earned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(weeklyGoalProvider);
    if (saved.isLoading) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final goal = saved.value;
    final soFar = toPesewas(earned ?? '');
    final reached = goal != null && soFar != null && soFar >= goal;
    final amounts = goal == null
        ? null
        : (soFar == null ? '–' : cedis(earned!), cedis(fromPesewas(goal)));
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DriverCardTitle(l10n.driverGoalTitle, large: true),
              ),
              TextButton(
                onPressed: () => _edit(context, ref, goal),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: TroskyColors.textGreen,
                ),
                child: Text(
                  goal == null ? l10n.driverGoalSet : l10n.driverGoalChange,
                ),
              ),
            ],
          ),
          Text(
            amounts == null
                ? l10n.driverGoalEmpty
                : reached
                ? l10n.driverGoalReached(amounts.$1, amounts.$2)
                : l10n.driverGoalProgress(amounts.$1, amounts.$2),
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          if (goal != null) ...[
            const SizedBox(height: TroskySpacing.s10),
            // The text above says the same in words.
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(TroskyRadii.r6),
                child: LinearProgressIndicator(
                  value: ((soFar ?? 0) / goal).clamp(0.0, 1.0),
                  minHeight: 8,
                  color: TroskyColors.green,
                  backgroundColor: TroskyColors.greenA10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int? goal) async {
    final telemetry = ref.read(telemetryProvider);
    final notifier = ref.read(weeklyGoalProvider.notifier);
    final answer = await showDialog<({int? pesewas})>(
      context: context,
      builder: (_) => _GoalDialog(goal: goal),
    );
    if (answer == null) return;
    await notifier.set(answer.pesewas);
    // Never the amount: it says what someone hopes to earn.
    telemetry.emit(
      TelemetryEvent('driver_goal_saved', {'removed': answer.pesewas == null}),
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({required this.goal});

  final int? goal;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final _amount = TextEditingController(
    text: switch (widget.goal) {
      null => '',
      final goal => fromPesewas(goal).replaceFirst(RegExp(r'\.00$'), ''),
    },
  );
  bool _tried = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final pesewas = parseGoal(_amount.text);
    if (pesewas == null) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop((pesewas: pesewas));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.driverGoalTitle),
      content: TextField(
        controller: _amount,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          ...decimalCommaFormatters(context),
          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
          LengthLimitingTextInputFormatter(10),
        ],
        onChanged: (_) {
          if (_tried) setState(() {});
        },
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: l10n.driverGoalAmount,
          prefixText: '₵ ',
          errorText: _tried && parseGoal(_amount.text) == null
              ? l10n.driverGoalInvalid
              : null,
        ),
      ),
      actions: [
        if (widget.goal != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop((pesewas: null)),
            child: Text(l10n.driverGoalRemove),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(onPressed: _save, child: Text(l10n.driverGoalSave)),
      ],
    );
  }
}
