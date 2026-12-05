import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imrpo/core/l10n/l10n_entity_strings.dart';
import 'package:imrpo/core/theme/app_decorations.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/core/utils/money_format.dart';
import 'package:imrpo/features/expenses_tab/presentation/bloc/expenses_tab_bloc.dart';
import 'package:imrpo/features/incomes_tab/presentation/bloc/incomes_tab_bloc.dart';
import 'package:imrpo/features/weekly_report/domain/week_period.dart';
import 'package:imrpo/features/weekly_report/domain/weekly_report_calculator.dart';
import 'package:imrpo/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key});

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  late WeekPeriod _week;
  late WeekPeriod _latest;

  @override
  void initState() {
    super.initState();
    _latest = WeekPeriod.lastCompleted(DateTime.now());
    _week = _latest;
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureLoaded());
  }

  void _ensureLoaded() {
    if (!mounted) return;
    final expenses = context.read<ExpensesTabBloc>();
    if (expenses.state.status == ExpensesTabStatus.initial) {
      expenses.add(const LoadExpensesEvent());
    }
    final incomes = context.read<IncomesTabBloc>();
    if (incomes.state.status == IncomesTabStatus.initial) {
      incomes.add(const LoadIncomesEvent());
    }
  }

  bool get _canGoForward =>
      _week.start.isBefore(_latest.start);

  String _rangeLabel(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final start = DateFormat.MMMd(locale).format(_week.start);
    final end = DateFormat.MMMd(locale).format(_week.end);
    return '$start – $end';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: Text(
          l10n.weeklyReportTitle,
          style: TextStyle(color: AppColors.textColor, fontSize: 20),
        ),
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textColor,
        elevation: 0,
      ),
      body: BlocBuilder<IncomesTabBloc, IncomesTabState>(
        builder: (context, incomeState) {
          return BlocBuilder<ExpensesTabBloc, ExpensesTabState>(
            builder: (context, expenseState) {
              final loading =
                  expenseState.status == ExpensesTabStatus.loadingAll ||
                  incomeState.status == IncomesTabStatus.loadingAll;
              final snapshot = WeeklyReportCalculator.build(
                week: _week,
                expenses: expenseState.expenses,
                incomes: incomeState.incomes,
              );
              final maxDay = snapshot.days.fold<double>(
                0,
                (max, day) => day.amount > max ? day.amount : max,
              );

              return Column(
                children: [
                  _WeekBar(
                    label: _rangeLabel(context),
                    canGoForward: _canGoForward,
                    onPrevious: () => setState(() => _week = _week.previous()),
                    onNext: _canGoForward
                        ? () {
                            final nextStart = _week.start.add(
                              const Duration(days: 7),
                            );
                            setState(() {
                              _week = WeekPeriod(
                                start: nextStart,
                                end: _week.end.add(const Duration(days: 7)),
                              );
                            });
                          }
                        : null,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        if (loading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primaryInk,
                              ),
                            ),
                          ),
                        _SpentHero(snapshot: snapshot),
                        const SizedBox(height: 12),
                        Text(
                          l10n.weeklyReportCompared(
                            Money.format(snapshot.previousExpenses),
                            snapshot.expenseChangeLabel,
                          ),
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStat(
                                label: l10n.balanceStatExpense,
                                amount: snapshot.expenses,
                                color: AppColors.expense,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MiniStat(
                                label: l10n.balanceStatIncome,
                                amount: snapshot.income,
                                color: AppColors.income,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n.weeklyReportByDay,
                          style: TextStyle(
                            color: AppColors.textColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (snapshot.expenses <= 0)
                          Text(
                            l10n.weeklyReportEmpty,
                            style: TextStyle(color: AppColors.textMuted),
                          )
                        else
                          SizedBox(
                            height: 140,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (final day in snapshot.days)
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Expanded(
                                            child: Align(
                                              alignment: Alignment.bottomCenter,
                                              child: FractionallySizedBox(
                                                heightFactor: maxDay <= 0
                                                    ? 0.04
                                                    : (day.amount / maxDay)
                                                        .clamp(0.04, 1.0),
                                                widthFactor: 1,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: AppColors.expense
                                                        .withValues(alpha: 0.85),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            DateFormat.E(locale).format(day.day),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (snapshot.expenseByCategory.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            l10n.expenseByCategory,
                            style: TextStyle(
                              color: AppColors.textColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final entry
                              in snapshot.expenseByCategory.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      localizeExpenseCategory(l10n, entry.key),
                                      style: TextStyle(
                                        color: AppColors.textColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    Money.format(entry.value),
                                    style: TextStyle(
                                      color: AppColors.expense,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _SpentHero extends StatelessWidget {
  final WeeklyReportSnapshot snapshot;

  const _SpentHero({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.weeklyReportSpent,
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            Money.format(snapshot.expenses),
            style: TextStyle(
              color: AppColors.expense,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            Money.format(amount),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  final String label;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  const _WeekBar({
    required this.label,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            onPressed: canGoForward ? onNext : null,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
  }
}
