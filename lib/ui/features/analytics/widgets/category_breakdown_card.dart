import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/pixel_fx.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

class CategoryBreakdownCard extends StatelessWidget {
  const CategoryBreakdownCard({
    required this.showIncomeBreakdown,
    required this.selectedSlice,
    required this.shares,
    required this.activeTotal,
    required this.privacyHidden,
    required this.onToggleIncome,
    required this.onSelectSlice,
    required this.onInspectShare,
    super.key,
  });

  final bool showIncomeBreakdown;
  final int selectedSlice;
  final List<CategorySpendShare> shares;
  final Money activeTotal;
  final bool privacyHidden;
  final ValueChanged<bool> onToggleIncome;
  final ValueChanged<int> onSelectSlice;
  final ValueChanged<CategorySpendShare> onInspectShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validSlice =
        selectedSlice >= 0 && selectedSlice < shares.length ? selectedSlice : -1;
    final activeShare = validSlice >= 0 ? shares[validSlice] : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('По категориям', 'By Category'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: AppleSlidingToggle<bool>(
                    compact: true,
                    segments: [
                      (value: false, label: context.l10n.expenses, icon: null),
                      (value: true, label: context.l10n.income, icon: null),
                    ],
                    selected: showIncomeBreakdown,
                    onChanged: onToggleIncome,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (shares.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: Text(
                    showIncomeBreakdown
                        ? context.tr(
                            'За этот месяц доходов пока нет',
                            'No income recorded this month',
                          )
                        : context.tr(
                            'За этот месяц расходов пока нет',
                            'No expenses recorded this month',
                          ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 192,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      PieChartData(
                        centerSpaceRadius: 56,
                        sectionsSpace: shares.length > 1 ? 2.5 : 0,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (event is! FlTapUpEvent) return;
                            final idx =
                                response?.touchedSection?.touchedSectionIndex ??
                                    -1;
                            if (idx < 0 || idx >= shares.length) return;
                            HapticFeedback.selectionClick();
                            onSelectSlice(selectedSlice == idx ? -1 : idx);
                          },
                        ),
                        sections: [
                          for (var i = 0; i < shares.length; i++)
                            PieChartSectionData(
                              color: Color(shares[i].category.colorArgb),
                              value: math.max(
                                shares[i].amountInBase.minorUnits.toDouble(),
                                1.0,
                              ),
                              radius: validSlice == i ? 38 : 30,
                              title: shares[i].percentage >= 9
                                  ? '${shares[i].percentage.toStringAsFixed(0)}%'
                                  : '',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 98,
                      child: GestureDetector(
                        onTap: activeShare == null
                            ? null
                            : () => onSelectSlice(-1),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              activeShare != null
                                  ? localizedCategoryName(
                                      context,
                                      activeShare.category,
                                    )
                                  : (showIncomeBreakdown
                                      ? context.tr(
                                          'Всего доходов',
                                          'Total income',
                                        )
                                      : context.tr(
                                          'Всего расходов',
                                          'Total spent',
                                        )),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formatMaskedAmount(
                                  activeShare?.amountInBase ?? activeTotal,
                                  hidden: privacyHidden,
                                  omitZeroDecimals: true,
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                            if (activeShare != null)
                              Text(
                                '${activeShare.percentage.toStringAsFixed(1)}%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Color(activeShare.category.colorArgb),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (activeShare != null && activeShare.transactions.isNotEmpty)
                Center(
                  child: TextButton.icon(
                    onPressed: () => onInspectShare(activeShare),
                    icon: const Icon(Icons.list_alt_rounded, size: 17),
                    label: Text(
                      context.tr(
                        'Операции в категории (${activeShare.transactionCount})',
                        'View transactions (${activeShare.transactionCount})',
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              for (var i = 0; i < shares.length; i++)
                _CategoryShareRow(
                  share: shares[i],
                  selected: validSlice == i,
                  isTopExpense: !showIncomeBreakdown && i == 0,
                  privacyHidden: privacyHidden,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (selectedSlice == i &&
                        shares[i].transactions.isNotEmpty) {
                      onInspectShare(shares[i]);
                    } else {
                      onSelectSlice(i);
                    }
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryShareRow extends StatelessWidget {
  const _CategoryShareRow({
    required this.share,
    required this.selected,
    required this.privacyHidden,
    required this.onTap,
    this.isTopExpense = false,
  });

  final CategorySpendShare share;
  final bool selected;
  final bool privacyHidden;
  final VoidCallback onTap;
  final bool isTopExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(share.category.colorArgb);
    final avgMinor = share.transactionCount > 0
        ? share.amountInBase.minorUnits ~/ share.transactionCount
        : 0;
    final avgCheck = Money(
      minorUnits: avgMinor,
      currency: share.amountInBase.currency,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: color.withValues(alpha: 0.16),
                  child: Icon(
                    AppIcons.byKey(share.category.iconKey),
                    size: 13,
                    color: color,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              localizedCategoryName(context, share.category),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight:
                                    selected ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isTopExpense) ...[
                            const SizedBox(width: 5),
                            const PixelFxSprite(
                              kind: PixelFxKind.flame,
                              size: 13,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        context.tr(
                          '${share.transactionCount} оп. • ср. ${formatMaskedAmount(avgCheck, hidden: privacyHidden, omitZeroDecimals: true)}',
                          '${share.transactionCount} ops • avg ${formatMaskedAmount(avgCheck, hidden: privacyHidden, omitZeroDecimals: true)}',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMaskedAmount(
                        share.amountInBase,
                        hidden: privacyHidden,
                        omitZeroDecimals: true,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    Text(
                      '${share.percentage.toStringAsFixed(1)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.6),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (share.percentage / 100.0).clamp(0.0, 1.0),
                minHeight: 5,
                color: color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
