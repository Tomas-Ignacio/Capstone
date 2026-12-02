import 'package:flutter_test/flutter_test.dart';

import 'package:finanzas_app/services/demo_data_builder.dart';

void main() {
  final scenario = DemoDataBuilder.build(referenceDate: DateTime(2026, 11, 19));

  test('creates a six-month financial history with a realistic salary', () {
    final salaries = scenario.transactions
        .where((transaction) => transaction.category == 'Sueldo')
        .toList();

    expect(salaries, hasLength(6));
    expect(
      salaries.every((transaction) => transaction.amount == 1050000),
      isTrue,
    );
    expect(salaries.map((transaction) => transaction.monthKey).toSet(), {
      '2026-06',
      '2026-07',
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
    });
  });

  test('includes varied daily-life expenses, budgets and savings goals', () {
    final expenses = scenario.transactions
        .where((transaction) => transaction.type == 'gasto')
        .toList();

    expect(expenses, isNotEmpty);
    expect(
      expenses.every((transaction) => transaction.description.isNotEmpty),
      isTrue,
    );
    expect(
      expenses.map((transaction) => transaction.category).toSet(),
      containsAll({'Vivienda', 'Comida', 'Combustible', 'Salud'}),
    );
    expect(scenario.budgets, hasLength(6));
    expect(
      scenario.budgets.every((budget) => budget.month == '2026-11'),
      isTrue,
    );
    expect(
      scenario.budgets.map((budget) => budget.category).toSet(),
      containsAll({'Vivienda', 'Comida', 'Combustible', 'Ocio'}),
    );
    expect(scenario.savingsGoals.map((goal) => goal.name).toSet(), {
      'Vacaciones de verano',
      'Celular nuevo',
    });
  });

  test(
    'uses different monthly spending totals instead of a uniform pattern',
    () {
      final expensesByMonth = <String, double>{};
      for (final transaction in scenario.transactions.where(
        (transaction) => transaction.type == 'gasto',
      )) {
        expensesByMonth.update(
          transaction.monthKey,
          (amount) => amount + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      }

      expect(expensesByMonth, hasLength(6));
      expect(expensesByMonth.values.toSet(), hasLength(greaterThan(4)));
      expect(
        expensesByMonth['2026-09'],
        greaterThan(expensesByMonth['2026-10']!),
      );
      expect(expensesByMonth['2026-06'], closeTo(716000, .1));
      expect(expensesByMonth['2026-09'], greaterThan(1400000));
      expect(expensesByMonth['2026-10'], lessThan(700000));
    },
  );

  test('places the Fiestas Patrias bonus in September when it is in range', () {
    final decemberScenario = DemoDataBuilder.build(
      referenceDate: DateTime(2026, 12, 19),
    );
    final bonus = decemberScenario.transactions.singleWhere(
      (transaction) => transaction.description == 'Bono de Fiestas Patrias',
    );

    expect(bonus.monthKey, '2026-09');
  });

  test('keeps December realistic with salary paid and low spending', () {
    final decemberScenario = DemoDataBuilder.build(
      referenceDate: DateTime(2026, 12, 2),
    );
    final decemberTransactions = decemberScenario.transactions
        .where((transaction) => transaction.monthKey == '2026-12')
        .toList();
    final decemberExpenses = decemberTransactions
        .where((transaction) => transaction.type == 'gasto')
        .toList();
    final totalExpenses = decemberExpenses.fold<double>(
      0,
      (total, transaction) => total + transaction.amount,
    );

    expect(
      decemberTransactions
          .singleWhere((transaction) => transaction.category == 'Sueldo')
          .amount,
      1050000,
    );
    expect(totalExpenses, greaterThan(0));
    expect(totalExpenses, lessThan(100000));
    expect(
      decemberExpenses.map((transaction) => transaction.description),
      contains('Compras iniciales de diciembre'),
    );
  });
}
