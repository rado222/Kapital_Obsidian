import 'package:flutter/material.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/pixel_fx.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

class AnalyticsKpiCard extends StatelessWidget {
  const AnalyticsKpiCard({
    required this.monthLabel,
    required this.summary,
    required this.prevIncome,
    required this.prevExpense,
    required this.privacyHidden,
    required this.onPrevMonth,
    required this.onResetMonth,
    required this.onNextMonth,
    super.key,
  });

  final String monthLabel;
  final AnalyticsSummary summary;
  final Money prevIncome;
  final Money prevExpense;
  final bool privacyHidden;
  final VoidCallback onPrevMonth;
  final VoidCallback onResetMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incDelta = _deltaLabel(
      context,
      summary.periodIncome.minorUnits,
      prevIncome.minorUnits,
    );
    final expDelta = _deltaLabel(
      context,
      summary.periodExpense.minorUnits,
      prevExpense.minorUnits,
    );

    final incMinor = summary.periodIncome.minorUnits;
    final expMinor = summary.periodExpense.minorUnits;
    final totalFlowMinor = incMinor + expMinor;
    final incomeFlex = totalFlowMinor > 0
        ? ((incMinor * 1000) ~/ totalFlowMinor).clamp(0, 1000)
        : 0;
    final expenseFlex = totalFlowMinor > 0 ? 1000 - incomeFlex : 0;
    final isDeficit = summary.periodNetFlow.isNegative;
    final savingsAccent = isDeficit
        ? AppTheme.expenseColor(context)
        : (summary.periodNetFlow.isPositive
            ? AppTheme.incomeColor(context)
            : theme.colorScheme.onSurfaceVariant);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: onPrevMonth,
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: onResetMonth,
                    child: Text(
                      monthLabel.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: onNextMonth,
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                ),
              ],
            ),
            const Divider(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniAnalyticsKpi(
                    label: context.tr('Поток', 'Net Flow'),
                    value: formatMaskedAmount(
                      summary.periodNetFlow,
                      hidden: privacyHidden,
                      showPlusSign: true,
                    ),
                    color: summary.periodNetFlow.isNegative
                        ? AppTheme.expenseColor(context)
                        : AppTheme.incomeColor(context),
                  ),
                ),
                Expanded(
                  child: _MiniAnalyticsKpi(
                    label: context.tr('Ср. расход/день', 'Avg spend/day'),
                    value: formatMaskedAmount(
                      summary.averageDailyExpense,
                      hidden: privacyHidden,
                      omitZeroDecimals: true,
                    ),
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: savingsAccent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        isDeficit
                            ? context.tr('Дефицит', 'Deficit')
                            : context.tr('Сбережения', 'Savings'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: savingsAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${summary.savingsRatePercent.toStringAsFixed(0)}%',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: savingsAccent,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (summary.periodIncome.isPositive) ...[
                        const PixelFxSprite(kind: PixelFxKind.coin, size: 13),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          '${context.l10n.income}: ${formatMaskedAmount(summary.periodIncome, hidden: privacyHidden, showPlusSign: true, omitZeroDecimals: true)}${incDelta ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppTheme.incomeColor(context),
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${context.l10n.expenses}: ${privacyHidden ? '•••• ${summary.periodExpense.currency.symbol}' : (summary.periodExpense.isZero ? summary.periodExpense.format(omitZeroDecimals: true) : (-summary.periodExpense).format(omitZeroDecimals: true))}${expDelta ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.expenseColor(context),
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            if (totalFlowMinor > 0) ...[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 6,
                  child: Row(
                    children: [
                      if (incomeFlex > 0)
                        Expanded(
                          flex: incomeFlex,
                          child: Container(
                            color: AppTheme.incomeColor(context),
                          ),
                        ),
                      if (incomeFlex > 0 && expenseFlex > 0)
                        const SizedBox(width: 2),
                      if (expenseFlex > 0)
                        Expanded(
                          flex: expenseFlex,
                          child: Container(
                            color: AppTheme.expenseColor(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String? _deltaLabel(BuildContext context, int curr, int prev) {
    if (prev <= 0 || curr == prev) return null;
    final pct = (((curr - prev) / prev) * 100).round();
    final sign = pct > 0 ? '+' : '';
    return ' ($sign$pct%)';
  }
}

class _MiniAnalyticsKpi extends StatelessWidget {
  const _MiniAnalyticsKpi({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class StatTileBox extends StatelessWidget {
  const StatTileBox({
    required this.label,
    required this.value,
    required this.hint,
    required this.accent,
    super.key,
  });

  final String label;
  final String value;
  final String hint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.secondaryGroupedSurface(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: accent,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class LegendDot extends StatelessWidget {
  const LegendDot({required this.color, required this.label, super.key});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
