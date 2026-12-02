import 'package:flutter_test/flutter_test.dart';

import 'package:finanzas_app/models/transaccion.dart';
import 'package:finanzas_app/services/financial_insights.dart';

void main() {
  test('alerta cuando el gasto mensual está cerca del límite', () {
    final insights = FinancialInsights.analyze(
      monthlyIncome: 800000,
      monthlyExpenses: 360000,
      categoryExpenses: const {'Comida': 220000, 'Transporte': 140000},
      totalBudget: 400000,
    );

    expect(insights.first.kind, FinancialInsightKind.budgetAlert);
    expect(insights.first.title, 'Presupuesto casi agotado');
  });

  test('destaca la categoría que concentra el gasto', () {
    final insights = FinancialInsights.analyze(
      monthlyIncome: 900000,
      monthlyExpenses: 300000,
      categoryExpenses: const {'Comida': 180000, 'Ocio': 120000},
      totalBudget: 0,
    );

    expect(insights.first.kind, FinancialInsightKind.categoryFocus);
    expect(insights.first.message, contains('Comida'));
  });

  test('compara los gastos del mes con el mes anterior', () {
    final comparison = FinancialInsights.compareMonthlyExpenses(
      currentMonth: 180000,
      previousMonth: 225000,
    );

    expect(comparison.isSaving, isTrue);
    expect(comparison.difference, 45000);
  });

  test(
    'averages each expense category across the last six calendar months',
    () {
      final averages = FinancialInsights.averageCategoryExpenses(
        transactions: [
          Transaccion(
            categoriaId: 1,
            monto: 120000,
            fecha: '2026-07-05',
            tipo: 'gasto',
          ),
          Transaccion(
            categoriaId: 1,
            monto: 180000,
            fecha: '2026-12-02',
            tipo: 'gasto',
          ),
          Transaccion(
            categoriaId: 2,
            monto: 360000,
            fecha: '2026-09-03',
            tipo: 'gasto',
          ),
          Transaccion(
            categoriaId: 1,
            monto: 500000,
            fecha: '2026-06-30',
            tipo: 'gasto',
          ),
          Transaccion(
            categoriaId: 2,
            monto: 1000000,
            fecha: '2026-12-01',
            tipo: 'ingreso',
          ),
        ],
        categoryNames: const {1: 'Comida', 2: 'Vivienda'},
        referenceDate: DateTime(2026, 12, 2),
      );

      expect(averages['Comida'], 50000);
      expect(averages['Vivienda'], 60000);
      expect(averages, isNot(contains('Sin categoría')));
    },
  );
}
