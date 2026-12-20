import 'package:flutter/material.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

/// Side-by-side view of personal and business balances and period cash flow.
class AccountPurposeSummaryCard extends StatelessWidget {
  const AccountPurposeSummaryCard({
    required this.monthLabel,
    required this.personalBalance,
    required this.businessBalance,
    required this.personalIncome,
    required this.personalExpense,
    required this.businessIncome,
    required this.businessExpense,
    required this.privacyHidden,
    super.key,
  });

  final String monthLabel;
  final Money personalBalance;
  final Money businessBalance;
  final Money personalIncome;
  final Money personalExpense;
  final Money businessIncome;
  final Money businessExpense;
  final bool privacyHidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: theme.colorScheme.primary,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('Личное и бизнес', 'Personal & business'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  monthLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _PurposeColumn(
                    title: context.tr('Личные деньги', 'Personal'),
                    balance: personalBalance,
                    income: personalIncome,
                    expense: personalExpense,
                    hidden: privacyHidden,
                    accent: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 1,
                  height: 104,
                  color: theme.dividerColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PurposeColumn(
                    title: context.tr('Бизнес-деньги', 'Business'),
                    balance: businessBalance,
                    income: businessIncome,
                    expense: businessExpense,
                    hidden: privacyHidden,
                    accent: theme.colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Переводы между личными и бизнес-счетами не считаются доходом или расходом.',
                'Transfers between personal and business wallets are not counted as income or expense.',
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurposeColumn extends StatelessWidget {
  const _PurposeColumn({
    required this.title,
    required this.balance,
    required this.income,
    required this.expense,
    required this.hidden,
    required this.accent,
  });

  final String title;
  final Money balance;
  final Money income;
  final Money expense;
  final bool hidden;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            color: accent,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatMaskedAmount(balance, hidden: hidden),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
        const SizedBox(height: 7),
        _CashflowLine(
          label: context.tr('Доход', 'Income'),
          amount: income,
          hidden: hidden,
          color: theme.colorScheme.tertiary,
        ),
        const SizedBox(height: 3),
        _CashflowLine(
          label: context.tr('Расход', 'Expense'),
          amount: expense,
          hidden: hidden,
          color: theme.colorScheme.error,
        ),
      ],
    );
  }
}

class _CashflowLine extends StatelessWidget {
  const _CashflowLine({
    required this.label,
    required this.amount,
    required this.hidden,
    required this.color,
  });

  final String label;
  final Money amount;
  final bool hidden;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Flexible(
          child: Text(
            formatMaskedAmount(amount, hidden: hidden),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}
