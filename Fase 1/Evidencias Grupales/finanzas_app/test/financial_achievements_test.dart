import 'package:flutter_test/flutter_test.dart';

import 'package:finanzas_app/services/financial_achievements.dart';

void main() {
  test('unlocks planning achievements from meaningful financial activity', () {
    final achievements = FinancialAchievements.evaluate(
      totalTransactions: 8,
      budgetCount: 1,
      savingsGoalCount: 1,
      monthlyIncome: 1000000,
      monthlyExpenses: 780000,
    );

    expect(achievements, hasLength(4));
    expect(
      achievements.where((achievement) => achievement.unlocked),
      hasLength(4),
    );
  });

  test('keeps achievements in progress when the user has just started', () {
    final achievements = FinancialAchievements.evaluate(
      totalTransactions: 2,
      budgetCount: 0,
      savingsGoalCount: 0,
      monthlyIncome: 0,
      monthlyExpenses: 0,
    );

    final tracking = achievements.first;
    expect(tracking.title, 'Registro activo');
    expect(tracking.unlocked, isFalse);
    expect(tracking.progressText, '2/5 movimientos');
  });
}
