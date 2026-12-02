class FinancialAchievement {
  const FinancialAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
    required this.progressText,
  });

  final String id;
  final String title;
  final String description;
  final int progress;
  final int target;
  final String progressText;

  bool get unlocked => progress >= target;
  double get progressRatio => (progress / target).clamp(0, 1).toDouble();
}

class FinancialAchievements {
  static List<FinancialAchievement> evaluate({
    required int totalTransactions,
    required int budgetCount,
    required int savingsGoalCount,
    required double monthlyIncome,
    required double monthlyExpenses,
  }) {
    final hasMonthlyBalance =
        monthlyIncome > 0 && monthlyExpenses <= monthlyIncome;
    final registeredTransactions = totalTransactions.clamp(0, 5).toInt();

    return [
      FinancialAchievement(
        id: 'active-tracking',
        title: 'Registro activo',
        description: 'Registra 5 movimientos para conocer tus hábitos.',
        progress: registeredTransactions,
        target: 5,
        progressText: '$registeredTransactions/5 movimientos',
      ),
      FinancialAchievement(
        id: 'first-budget',
        title: 'Planificador',
        description: 'Crea un presupuesto por categoría.',
        progress: budgetCount > 0 ? 1 : 0,
        target: 1,
        progressText: budgetCount > 0
            ? 'Presupuesto creado'
            : 'Crea 1 presupuesto',
      ),
      FinancialAchievement(
        id: 'saving-goal',
        title: 'Meta en marcha',
        description: 'Define una meta que quieras alcanzar.',
        progress: savingsGoalCount > 0 ? 1 : 0,
        target: 1,
        progressText: savingsGoalCount > 0 ? 'Meta creada' : 'Crea 1 meta',
      ),
      FinancialAchievement(
        id: 'monthly-balance',
        title: 'Mes equilibrado',
        description: 'Mantén los gastos bajo tus ingresos este mes.',
        progress: hasMonthlyBalance ? 1 : 0,
        target: 1,
        progressText: hasMonthlyBalance
            ? 'Vas gastando dentro de tus ingresos'
            : 'Registra ingresos y gastos',
      ),
    ];
  }
}
