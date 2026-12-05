import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imrpo/core/helpers/association_ledger_access.dart';
import 'package:imrpo/core/helpers/supabase_auth_helper.dart';
import 'package:imrpo/core/l10n/l10n_entity_strings.dart';
import 'package:imrpo/core/services/association_context.dart';
import 'package:imrpo/core/services/daily_check_in_store.dart';
import 'package:imrpo/core/services/expense_shortcuts_store.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/core/utils/money_format.dart';
import 'package:imrpo/core/widgets/app_toast.dart';
import 'package:imrpo/features/expenses_tab/domain/entities/expense_shortcut.dart';
import 'package:imrpo/features/expenses_tab/presentation/bloc/expenses_tab_bloc.dart';
import 'package:imrpo/features/expenses_tab/presentation/utils/show_expense_sheet.dart';
import 'package:imrpo/features/expenses_tab/presentation/widgets/add_expense_sheet.dart';
import 'package:imrpo/features/incomes_tab/presentation/bloc/incomes_tab_bloc.dart';
import 'package:imrpo/features/incomes_tab/presentation/utils/show_income_sheet.dart';
import 'package:imrpo/features/incomes_tab/presentation/widgets/add_income_sheet.dart';
import 'package:imrpo/l10n/app_localizations.dart';

/// Asks for today's log when the open ledger has nothing recorded yet.
class DailyCheckInCard extends StatefulWidget {
  const DailyCheckInCard({super.key});

  @override
  State<DailyCheckInCard> createState() => _DailyCheckInCardState();
}

class _DailyCheckInCardState extends State<DailyCheckInCard> {
  bool _expensesReady = false;
  bool _incomesReady = false;
  bool _logging = false;
  String? _pendingLabel;

  @override
  Widget build(BuildContext context) {
    final store = getIt<DailyCheckInStore>();
    final associations = getIt<AssociationContext>();
    final shortcuts = getIt<ExpenseShortcutsStore>();

    return ListenableBuilder(
      listenable: Listenable.merge([store, associations, shortcuts]),
      builder: (context, _) {
        final expenses = context.watch<ExpensesTabBloc>().state;
        final incomes = context.watch<IncomesTabBloc>().state;
        if (expenses.status == ExpensesTabStatus.initial) {
          _expensesReady = false;
        } else if (expenses.status == ExpensesTabStatus.loaded) {
          _expensesReady = true;
        }
        if (incomes.status == IncomesTabStatus.initial) {
          _incomesReady = false;
        } else if (incomes.status == IncomesTabStatus.loaded) {
          _incomesReady = true;
        }

        final l10n = AppLocalizations.of(context)!;
        final visible = _visible(store, expenses, incomes);
        final shortcutItems = shortcuts.items;

        return MultiBlocListener(
          listeners: [
            BlocListener<ExpensesTabBloc, ExpensesTabState>(
              listenWhen: (previous, current) =>
                  _logging &&
                  previous.status == ExpensesTabStatus.loadingAdd &&
                  current.status == ExpensesTabStatus.loaded,
              listener: (context, state) => _finishLog(success: true),
            ),
            BlocListener<ExpensesTabBloc, ExpensesTabState>(
              listenWhen: (previous, current) =>
                  _logging && current.status == ExpensesTabStatus.errorAdd,
              listener: (context, state) =>
                  _finishLog(success: false, error: state.error),
            ),
            BlocListener<IncomesTabBloc, IncomesTabState>(
              listenWhen: (previous, current) =>
                  _logging &&
                  previous.status == IncomesTabStatus.loadingAdd &&
                  current.status == IncomesTabStatus.loaded,
              listener: (context, state) => _finishLog(success: true),
            ),
            BlocListener<IncomesTabBloc, IncomesTabState>(
              listenWhen: (previous, current) =>
                  _logging && current.status == IncomesTabStatus.errorAdd,
              listener: (context, state) =>
                  _finishLog(success: false, error: state.message),
            ),
          ],
          child: visible
              ? _card(context, l10n, shortcutItems)
              : const SizedBox.shrink(),
        );
      },
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l10n,
    List<ExpenseShortcut> shortcutItems,
  ) {
    final store = getIt<DailyCheckInStore>();
    final palette = context.appPalette;
        final scope = _scope();

        return Material(
          color: palette.card,
          elevation: 10,
          shadowColor: palette.textPrimary.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.edit_calendar_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.dailyCheckInTitle,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.dailyCheckInSubtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.3,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.dailyCheckInLater,
                      onPressed: () => store.dismissForSession(scope),
                      icon: Icon(Icons.close_rounded, color: palette.textMuted),
                    ),
                  ],
                ),
                if (shortcutItems.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    l10n.expenseShortcutsSectionTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < shortcutItems.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _ShortcutChip(
                            shortcut: shortcutItems[i],
                            enabled: !_logging,
                            onTap: () => _logShortcut(shortcutItems[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        label: l10n.dailyCheckInExpense,
                        icon: Icons.trending_down_rounded,
                        color: AppColors.expense,
                        onTap: _logging
                            ? null
                            : () => showExpenseSheet(
                                context,
                                sheet: const AddExpenseSheet(),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionButton(
                        label: l10n.dailyCheckInIncome,
                        icon: Icons.trending_up_rounded,
                        color: AppColors.income,
                        onTap: _logging
                            ? null
                            : () => showIncomeSheet(
                                context,
                                sheet: const AddIncomeSheet(),
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: _logging ? null : () => _markQuiet(store, scope),
                  icon: Icon(
                    Icons.nights_stay_outlined,
                    size: 18,
                    color: palette.textMuted,
                  ),
                  label: Text(l10n.dailyCheckInQuiet),
                  style: TextButton.styleFrom(
                    foregroundColor: palette.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
        );
  }

  void _logShortcut(ExpenseShortcut shortcut) {
    if (_logging) return;
    setState(() {
      _logging = true;
      _pendingLabel = shortcut.displayLabel;
    });
    final now = DateTime.now();
    final title = shortcut.expenseTitle.trim().isEmpty
        ? shortcut.displayLabel
        : shortcut.expenseTitle;
    if (shortcut.type == 'income') {
      final source = (shortcut.incomeSource ?? shortcut.category).trim();
      context.read<IncomesTabBloc>().add(
        AddIncomeEvent(
          title: title,
          category: source.isEmpty ? shortcut.category : source,
          amount: shortcut.amountBase,
          date: now,
        ),
      );
      return;
    }
    context.read<ExpensesTabBloc>().add(
      AddExpenseEvent(
        title: title,
        category: shortcut.category,
        amount: shortcut.amountBase,
        date: now,
        incomeSource: shortcut.incomeSource,
      ),
    );
  }

  void _finishLog({required bool success, String? error}) {
    final label = _pendingLabel;
    _pendingLabel = null;
    if (mounted) setState(() => _logging = false);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (success && label != null) {
      AppToast.success(context, l10n.expenseShortcutLogged(label));
      return;
    }
    if (!success) {
      AppToast.show(context, localizeApiError(l10n, error), error: true);
    }
  }

  bool _visible(
    DailyCheckInStore store,
    ExpensesTabState expenses,
    IncomesTabState incomes,
  ) {
    if (!store.isLoaded || !SupabaseAuthHelper.isSignedIn) return false;
    if (!AssociationLedgerAccess.canEdit) return false;
    if (!_expensesReady || !_incomesReady) return false;

    final scope = _scope();
    if (store.dismissedFor(scope)) return false;
    final today = DateTime.now();
    if (store.isQuietDay(scope, today)) return false;

    final hasExpense = expenses.expenses.any(
      (expense) => DailyCheckInStore.isSameLocalDay(expense.date, today),
    );
    final hasIncome = incomes.incomes.any(
      (income) => DailyCheckInStore.isSameLocalDay(income.date, today),
    );
    return !hasExpense && !hasIncome;
  }

  String _scope() {
    return DailyCheckInStore.scopeFor(
      userId: SupabaseAuthHelper.userId,
      ledgerId: getIt<AssociationContext>().activeAssociationId,
    );
  }

  Future<void> _markQuiet(DailyCheckInStore store, String scope) async {
    await store.markQuietDay(scope, DateTime.now());
    if (!mounted) return;
    AppToast.success(
      context,
      AppLocalizations.of(context)!.dailyCheckInQuietSaved,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutChip extends StatelessWidget {
  final ExpenseShortcut shortcut;
  final bool enabled;
  final VoidCallback onTap;

  const _ShortcutChip({
    required this.shortcut,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = shortcut.type == 'income';
    final color = isIncome ? AppColors.income : AppColors.expense;
    final palette = context.appPalette;

    return Material(
      color: color.withValues(alpha: enabled ? 0.12 : 0.06),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isIncome ? Icons.trending_up_rounded : Icons.bolt_rounded,
                size: 16,
                color: enabled ? color : palette.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                shortcut.displayLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: enabled ? palette.textPrimary : palette.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                Money.format(shortcut.amountBase),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: enabled ? color : palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
