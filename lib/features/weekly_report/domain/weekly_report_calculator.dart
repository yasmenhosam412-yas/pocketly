import 'package:imrpo/features/budgets/domain/services/budget_calculator.dart';
import 'package:imrpo/features/expenses_tab/domain/entities/expense.dart';
import 'package:imrpo/features/incomes_tab/domain/entities/income.dart';
import 'package:imrpo/features/monthly_report/domain/services/monthly_report_calculator.dart';
import 'package:imrpo/features/weekly_report/domain/week_period.dart';

class WeeklyDaySpend {
  final DateTime day;
  final double amount;

  const WeeklyDaySpend({required this.day, required this.amount});
}

class WeeklyReportSnapshot {
  final WeekPeriod week;
  final double expenses;
  final double income;
  final double previousExpenses;
  final Map<String, double> expenseByCategory;
  final List<WeeklyDaySpend> days;

  const WeeklyReportSnapshot({
    required this.week,
    required this.expenses,
    required this.income,
    required this.previousExpenses,
    required this.expenseByCategory,
    required this.days,
  });

  String get expenseChangeLabel => MonthlyReportCalculator.formatPercentChange(
        expenses,
        previousExpenses,
      );
}

class WeeklyReportCalculator {
  static WeeklyReportSnapshot build({
    required WeekPeriod week,
    required List<Expense> expenses,
    required List<Income> incomes,
  }) {
    final previous = week.previous();
    final weekExpenses = expenses.where((e) => week.contains(e.date)).toList();
    final totals = <String, double>{};
    for (final expense in weekExpenses) {
      final key = BudgetCalculator.categoryKey(expense.category);
      totals[key] = (totals[key] ?? 0) + expense.amount;
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return WeeklyReportSnapshot(
      week: week,
      expenses: weekExpenses.fold<double>(0, (sum, e) => sum + e.amount),
      income: incomes
          .where((i) => week.contains(i.date))
          .fold<double>(0, (sum, i) => sum + i.amount),
      previousExpenses: expenses
          .where((e) => previous.contains(e.date))
          .fold<double>(0, (sum, e) => sum + e.amount),
      expenseByCategory: Map.fromEntries(entries),
      days: [
        for (final day in week.days)
          WeeklyDaySpend(
            day: day,
            amount: weekExpenses
                .where((e) => weekDay(e.date) == day)
                .fold<double>(0, (sum, e) => sum + e.amount),
          ),
      ],
    );
  }

  static DateTime weekDay(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
