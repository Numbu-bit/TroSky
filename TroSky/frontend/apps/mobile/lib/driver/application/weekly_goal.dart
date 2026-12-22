import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'driver_money_providers.dart';
import 'driver_providers.dart';

/// Shared-preferences key for the weekly goal, per account.
@visibleForTesting
String weeklyGoalKey(String userId) => 'driver.weekly_goal.$userId';

/// What the driver wants to earn a week, in pesewas; null without a goal
/// (decision 69). Kept on this phone only: the server has no such field.
class WeeklyGoal extends AsyncNotifier<int?> {
  @override
  Future<int?> build() async {
    final userId = ref.watch(driverAccountProvider);
    if (userId == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(weeklyGoalKey(userId));
      return saved != null && saved > 0 ? saved : null;
    } on Object {
      return null; // No goal shown beats an error on the money screen.
    }
  }

  /// Saves [pesewas], or removes the goal with null.
  Future<void> set(int? pesewas) async {
    final userId = ref.read(driverAccountProvider);
    if (userId == null) return;
    // A read still under way would put the old goal back over this one.
    await future;
    if (!ref.mounted) return;
    state = AsyncData(pesewas);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (pesewas == null) {
        await prefs.remove(weeklyGoalKey(userId));
      } else {
        await prefs.setInt(weeklyGoalKey(userId), pesewas);
      }
    } on Object {
      // Kept for as long as the app runs.
    }
  }
}

final weeklyGoalProvider = AsyncNotifierProvider<WeeklyGoal, int?>(
  WeeklyGoal.new,
);

/// A typed goal in pesewas, or null when it isn't an amount above zero.
int? parseGoal(String text) {
  final pesewas = toPesewas(text.trim().replaceAll(',', ''));
  return pesewas == null || pesewas <= 0 ? null : pesewas;
}
