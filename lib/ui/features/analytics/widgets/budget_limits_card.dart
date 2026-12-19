import 'package:flutter/material.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

/// Visual budget & spending limit tracker embedded directly in the Analytics tab.
class BudgetLimitsCard extends StatelessWidget {
  const BudgetLimitsCard({
    required this.budgetStatuses,
    required this.projectedMonthExpense,
    required this.privacyHidden,
    required this.onManageBudgets,
    super.key,
  });

  final List<BudgetProgress> budgetStatuses;
  final Money projectedMonthExpense;
  final bool privacyHidden;
  final VoidCallback onManageBudgets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exceededCount =
        budgetStatuses.where((b) => b.utilization >= 1.0).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Лимиты и бюджеты', 'Limits & Budgets'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        budgetStatuses.isEmpty
                            ? context.tr(
                                'Контроль расходов по месяцу и категориям',
                                'Control monthly and category spending',
                              )
                            : (exceededCount > 0
                                ? context.tr(
                                    'Превышено лимитов: $exceededCount из ${budgetStatuses.length}',
                                    '$exceededCount of ${budgetStatuses.length} limits exceeded',
                                  )
                                : context.tr(
                                    'Все лимиты (${budgetStatuses.length}) в норме',
                                    'All ${budgetStatuses.length} limits on track',
                                  )),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: exceededCount > 0
                              ? AppTheme.expenseColor(context)
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: exceededCount > 0
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onManageBudgets,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(
                    budgetStatuses.isEmpty
                        ? context.tr('Задать', 'Set up')
                        : context.tr('Лимиты', 'Manage'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (budgetStatuses.isEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryGroupedSurface(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    SquircleBadge(
                      size: 34,
                      radius: 10,
                      color: theme.colorScheme.primary,
                      child: Icon(
                        Icons.speed_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Месячный лимит не задан',
                              'No monthly limit configured',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (projectedMonthExpense.isPositive)
                            Text(
                              context.tr(
                                'При текущем темпе трат: ~${formatMaskedAmount(projectedMonthExpense, hidden: privacyHidden, omitZeroDecimals: true)}/мес',
                                'At current pace: ~${formatMaskedAmount(projectedMonthExpense, hidden: privacyHidden, omitZeroDecimals: true)}/mo',
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < budgetStatuses.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _BudgetProgressRow(
                      progress: budgetStatuses[i],
                      privacyHidden: privacyHidden,
                      onTap: onManageBudgets,
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetProgressRow extends StatelessWidget {
  const _BudgetProgressRow({
    required this.progress,
    required this.privacyHidden,
    required this.onTap,
  });

  final BudgetProgress progress;
  final bool privacyHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = progress.category;
    final pct = (progress.utilization * 100).round();
    final isExceeded = progress.utilization >= 1.0;
    final isWarning = progress.utilization >= 0.75 && !isExceeded;

    final barColor = isExceeded
        ? AppTheme.expenseColor(context)
        : (isWarning
            ? const Color(0xFFD97706)
            : AppTheme.incomeColor(context));
    final iconColor =
        cat != null ? Color(cat.colorArgb) : theme.colorScheme.primary;
    final title = cat != null
        ? localizedCategoryName(context, cat)
        : context.tr('Общий лимит месяца', 'Overall Monthly Limit');

    final remainingLabel = progress.remainingInBase.isNegative
        ? context.tr(
            'Превышение на ${formatMaskedAmount(progress.remainingInBase.abs(), hidden: privacyHidden, omitZeroDecimals: true)}',
            'Over by ${formatMaskedAmount(progress.remainingInBase.abs(), hidden: privacyHidden, omitZeroDecimals: true)}',
          )
        : context.tr(
            'Осталось ${formatMaskedAmount(progress.remainingInBase, hidden: privacyHidden, omitZeroDecimals: true)}',
            '${formatMaskedAmount(progress.remainingInBase, hidden: privacyHidden, omitZeroDecimals: true)} left',
          );

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: iconColor.withValues(alpha: 0.14),
                  child: Icon(
                    cat != null
                        ? AppIcons.byKey(cat.iconKey)
                        : Icons.speed_rounded,
                    size: 13,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: barColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$pct%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: barColor,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.utilization.clamp(0.0, 1.0),
                minHeight: 6,
                color: barColor,
                backgroundColor: barColor.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '${formatMaskedAmount(progress.spentInBase, hidden: privacyHidden, omitZeroDecimals: true)} / ${formatMaskedAmount(progress.limitInBase, hidden: privacyHidden, omitZeroDecimals: true)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    remainingLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isExceeded
                          ? AppTheme.expenseColor(context)
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight:
                          isExceeded ? FontWeight.w700 : FontWeight.w500,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
