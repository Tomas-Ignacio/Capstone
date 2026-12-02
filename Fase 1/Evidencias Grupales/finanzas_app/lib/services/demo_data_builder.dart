class DemoTransactionSeed {
  const DemoTransactionSeed({
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    required this.type,
  });

  final String category;
  final double amount;
  final String date;
  final String description;
  final String type;

  String get monthKey => date.substring(0, 7);
}

class DemoBudgetSeed {
  const DemoBudgetSeed({
    required this.category,
    required this.amountLimit,
    required this.month,
  });

  final String category;
  final double amountLimit;
  final String month;
}

class DemoSavingsGoalSeed {
  const DemoSavingsGoalSeed({
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.createdAt,
  });

  final String name;
  final double targetAmount;
  final double currentAmount;
  final String createdAt;
}

class DemoScenario {
  const DemoScenario({
    required this.transactions,
    required this.budgets,
    required this.savingsGoals,
  });

  final List<DemoTransactionSeed> transactions;
  final List<DemoBudgetSeed> budgets;
  final List<DemoSavingsGoalSeed> savingsGoals;
}

class DemoDataBuilder {
  static DemoScenario build({DateTime? referenceDate}) {
    final reference = referenceDate ?? DateTime.now();
    final transactions = <DemoTransactionSeed>[];
    final supermarketExpenses = <double>[
      125000,
      275000,
      145000,
      240000,
      115000,
      225000,
    ];
    final mealExpenses = <double>[30000, 68000, 27000, 50000, 22000, 52000];
    final fuelExpenses = <double>[55000, 105000, 68000, 83000, 52000, 92000];
    final transportExpenses = <double>[
      26000,
      52000,
      32000,
      45000,
      27000,
      40000,
    ];
    final leisureExpenses = <double>[
      18000,
      170000,
      35000,
      115000,
      18000,
      105000,
    ];
    final serviceExpenses = <double>[
      102000,
      125000,
      96000,
      108000,
      98000,
      112000,
    ];
    final healthExpenses = <double>[0, 55000, 0, 25000, 0, 65000];
    final otherExpenses = <double>[0, 40000, 75000, 390000, 0, 75000];
    final otherDescriptions = <String>[
      '',
      'Compra para el hogar',
      'Mantención del hogar',
      'Reparación imprevista del hogar',
      '',
      'Regalo y gasto personal',
    ];

    for (var index = 0; index < 6; index++) {
      final month = DateTime(reference.year, reference.month - 5 + index);
      final isCurrentMonth =
          month.year == reference.year && month.month == reference.month;
      transactions.add(
        DemoTransactionSeed(
          category: 'Sueldo',
          amount: 1050000,
          date: _dateKey(month, 1),
          description: 'Sueldo mensual',
          type: 'ingreso',
        ),
      );

      if (isCurrentMonth) {
        final isDecember = month.month == DateTime.december;
        transactions.addAll([
          DemoTransactionSeed(
            category: 'Comida',
            amount: 36500,
            date: _dateKey(month, 2),
            description: isDecember
                ? 'Compras iniciales de diciembre'
                : 'Compras iniciales del mes',
            type: 'gasto',
          ),
          DemoTransactionSeed(
            category: 'Transporte',
            amount: 12000,
            date: _dateKey(month, 2),
            description: 'Traslado de la primera semana',
            type: 'gasto',
          ),
        ]);
        continue;
      }

      transactions.addAll([
        DemoTransactionSeed(
          category: 'Vivienda',
          amount: 360000,
          date: _dateKey(month, 3),
          description: 'Arriendo departamento',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Comida',
          amount: supermarketExpenses[index],
          date: _dateKey(month, 7),
          description: 'Compras de supermercado',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Combustible',
          amount: fuelExpenses[index],
          date: _dateKey(month, 9),
          description: 'Carga de combustible del vehículo',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Transporte',
          amount: transportExpenses[index],
          date: _dateKey(month, 11),
          description: 'Movilización y transporte público',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Servicios',
          amount: serviceExpenses[index],
          date: _dateKey(month, 14),
          description: 'Luz, agua, internet y teléfono',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Comida',
          amount: mealExpenses[index],
          date: _dateKey(month, 17),
          description: 'Almuerzos y compras menores',
          type: 'gasto',
        ),
        DemoTransactionSeed(
          category: 'Ocio',
          amount: leisureExpenses[index],
          date: _dateKey(month, 22),
          description: 'Panorama de fin de semana',
          type: 'gasto',
        ),
      ]);

      if (month.month == DateTime.september) {
        transactions.add(
          DemoTransactionSeed(
            category: 'Otro ingreso',
            amount: 125000,
            date: _dateKey(month, 15),
            description: 'Bono de Fiestas Patrias',
            type: 'ingreso',
          ),
        );
      }
      if (healthExpenses[index] > 0) {
        transactions.add(
          DemoTransactionSeed(
            category: 'Salud',
            amount: healthExpenses[index],
            date: _dateKey(month, 24),
            description: 'Farmacia, consulta o tratamiento médico',
            type: 'gasto',
          ),
        );
      }
      if (otherExpenses[index] > 0) {
        transactions.add(
          DemoTransactionSeed(
            category: 'Otro',
            amount: otherExpenses[index],
            date: _dateKey(month, 26),
            description: otherDescriptions[index],
            type: 'gasto',
          ),
        );
      }
    }

    final currentMonth = DateTime(reference.year, reference.month);
    return DemoScenario(
      transactions: transactions,
      budgets: [
        DemoBudgetSeed(
          category: 'Vivienda',
          amountLimit: 380000,
          month: _monthKey(currentMonth),
        ),
        DemoBudgetSeed(
          category: 'Comida',
          amountLimit: 300000,
          month: _monthKey(currentMonth),
        ),
        DemoBudgetSeed(
          category: 'Combustible',
          amountLimit: 120000,
          month: _monthKey(currentMonth),
        ),
        DemoBudgetSeed(
          category: 'Transporte',
          amountLimit: 70000,
          month: _monthKey(currentMonth),
        ),
        DemoBudgetSeed(
          category: 'Servicios',
          amountLimit: 150000,
          month: _monthKey(currentMonth),
        ),
        DemoBudgetSeed(
          category: 'Ocio',
          amountLimit: 100000,
          month: _monthKey(currentMonth),
        ),
      ],
      savingsGoals: [
        DemoSavingsGoalSeed(
          name: 'Vacaciones de verano',
          targetAmount: 1500000,
          currentAmount: 450000,
          createdAt: _dateKey(DateTime(reference.year, reference.month - 5), 5),
        ),
        DemoSavingsGoalSeed(
          name: 'Celular nuevo',
          targetAmount: 800000,
          currentAmount: 175000,
          createdAt: _dateKey(DateTime(reference.year, reference.month - 3), 8),
        ),
      ],
    );
  }

  static String _dateKey(DateTime date, int day) =>
      '${_monthKey(date)}-${day.toString().padLeft(2, '0')}';

  static String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';
}
