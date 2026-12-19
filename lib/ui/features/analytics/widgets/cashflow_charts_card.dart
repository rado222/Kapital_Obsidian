import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_kpi_card.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

enum _DailyChartFilter { all, expense, income }

class CashflowChartsSection extends StatefulWidget {
  const CashflowChartsSection({
    required this.dailyCashflow,
    required this.baseCurrency,
    required this.averageDailyExpense,
    this.overallBudgetLimit,
    this.privacyHidden = false,
    super.key,
  });

  final List<DailyCashflowPoint> dailyCashflow;
  final Currency baseCurrency;
  final Money averageDailyExpense;
  final Money? overallBudgetLimit;
  final bool privacyHidden;

  @override
  State<CashflowChartsSection> createState() => _CashflowChartsSectionState();
}

class _CashflowChartsSectionState extends State<CashflowChartsSection> {
  _DailyChartFilter _barFilter = _DailyChartFilter.all;
  bool _showExpenseTrend = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLoc = context.dateLocale;
    final dailyCashflow = widget.dailyCashflow;
    final baseCurrency = widget.baseCurrency;
    final privacyHidden = widget.privacyHidden;

    var maxIncMajor = 0.0;
    var maxExpMajor = 0.0;
    var hasAnyFlow = false;
    var activeExpenseDays = 0;
    DailyCashflowPoint? peakExpenseDay;

    var runningNetMinor = 0;
    var runningExpMinor = 0;
    var minNetMajor = 0.0;
    var maxNetMajor = 0.0;
    var maxCumExpMajor = 0.0;

    final netSpots = <FlSpot>[];
    final expSpots = <FlSpot>[];
    final netMinorByIndex = <int>[];
    final expMinorByIndex = <int>[];

    for (var i = 0; i < dailyCashflow.length; i++) {
      final d = dailyCashflow[i];
      final incMajor = d.incomeMinor / baseCurrency.minorFactor;
      final expMajor = d.expenseMinor / baseCurrency.minorFactor;
      if (d.incomeMinor > 0 || d.expenseMinor > 0) hasAnyFlow = true;
      if (d.expenseMinor > 0) {
        activeExpenseDays++;
        if (peakExpenseDay == null ||
            d.expenseMinor > peakExpenseDay.expenseMinor) {
          peakExpenseDay = d;
        }
      }

      maxIncMajor = math.max(maxIncMajor, incMajor);
      maxExpMajor = math.max(maxExpMajor, expMajor);

      runningNetMinor += d.incomeMinor - d.expenseMinor;
      runningExpMinor += d.expenseMinor;
      netMinorByIndex.add(runningNetMinor);
      expMinorByIndex.add(runningExpMinor);

      final netMajor = runningNetMinor / baseCurrency.minorFactor;
      final cumExpMajor = runningExpMinor / baseCurrency.minorFactor;
      minNetMajor = math.min(minNetMajor, netMajor);
      maxNetMajor = math.max(maxNetMajor, netMajor);
      maxCumExpMajor = math.max(maxCumExpMajor, cumExpMajor);
      netSpots.add(FlSpot(i.toDouble(), netMajor));
      expSpots.add(FlSpot(i.toDouble(), cumExpMajor));
    }

    final avgDailyExpMajor =
        widget.averageDailyExpense.minorUnits / baseCurrency.minorFactor;
    final showAvgLine = _barFilter != _DailyChartFilter.income &&
        widget.averageDailyExpense.minorUnits > 0;
    final effectiveExpMax =
        showAvgLine ? math.max(maxExpMajor, avgDailyExpMajor) : maxExpMajor;

    final isDiverging = _barFilter == _DailyChartFilter.all;
    final double barMinY;
    final double barMaxY;
    if (isDiverging) {
      final topSpan = maxIncMajor > 0 ? maxIncMajor * 1.18 : (effectiveExpMax > 0 ? effectiveExpMax * 0.25 : 50.0);
      final bottomSpan = effectiveExpMax > 0 ? effectiveExpMax * 1.18 : (maxIncMajor > 0 ? maxIncMajor * 0.25 : 50.0);
      barMinY = -bottomSpan;
      barMaxY = topSpan;
    } else if (_barFilter == _DailyChartFilter.expense) {
      barMinY = 0.0;
      barMaxY = effectiveExpMax > 0 ? effectiveExpMax * 1.18 : 100.0;
    } else {
      barMinY = 0.0;
      barMaxY = maxIncMajor > 0 ? maxIncMajor * 1.18 : 100.0;
    }

    final projectedMonthExpense = Money(
      minorUnits: widget.averageDailyExpense.minorUnits * dailyCashflow.length,
      currency: baseCurrency,
    );

    final overallLimitMajor = widget.overallBudgetLimit != null &&
            widget.overallBudgetLimit!.minorUnits > 0
        ? widget.overallBudgetLimit!.minorUnits / baseCurrency.minorFactor
        : null;

    final activeSpots = _showExpenseTrend ? expSpots : netSpots;
    final activeMinY = _showExpenseTrend
        ? 0.0
        : minNetMajor -
            ((maxNetMajor - minNetMajor) > 0
                ? (maxNetMajor - minNetMajor) * 0.16
                : 50.0);
    final rawExpMaxY = overallLimitMajor != null
        ? math.max(maxCumExpMajor, overallLimitMajor)
        : maxCumExpMajor;
    final activeMaxY = _showExpenseTrend
        ? (rawExpMaxY > 0 ? rawExpMaxY * 1.16 : 100.0)
        : maxNetMajor +
            ((maxNetMajor - minNetMajor) > 0
                ? (maxNetMajor - minNetMajor) * 0.16
                : 50.0);

    final trendAccent = _showExpenseTrend
        ? AppTheme.expenseColor(context)
        : (runningNetMinor < 0
            ? AppTheme.expenseColor(context)
            : AppTheme.incomeColor(context));
    final endingValue = Money(
      minorUnits: _showExpenseTrend ? runningExpMinor : runningNetMinor,
      currency: baseCurrency,
    );

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Движение по дням', 'Daily Cashflow'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_barFilter != _DailyChartFilter.expense)
                          LegendDot(
                            color: AppTheme.incomeColor(context),
                            label: context.tr('Дох', 'Inc'),
                          ),
                        if (_barFilter == _DailyChartFilter.all)
                          const SizedBox(width: 8),
                        if (_barFilter != _DailyChartFilter.income)
                          LegendDot(
                            color: AppTheme.expenseColor(context),
                            label: context.tr('Расх', 'Exp'),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppleSlidingToggle<_DailyChartFilter>(
                  compact: true,
                  segments: [
                    (
                      value: _DailyChartFilter.all,
                      label: context.tr('Все', 'All'),
                      icon: null,
                    ),
                    (
                      value: _DailyChartFilter.expense,
                      label: context.tr('Расходы', 'Expenses'),
                      icon: null,
                    ),
                    (
                      value: _DailyChartFilter.income,
                      label: context.tr('Доходы', 'Income'),
                      icon: null,
                    ),
                  ],
                  selected: _barFilter,
                  onChanged: (v) => setState(() => _barFilter = v),
                ),
                if (hasAnyFlow && peakExpenseDay != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: StatTileBox(
                          label: context.tr('Пик трат', 'Peak day'),
                          value: formatMaskedAmount(
                            Money(
                              minorUnits: peakExpenseDay.expenseMinor,
                              currency: baseCurrency,
                            ),
                            hidden: privacyHidden,
                            omitZeroDecimals: true,
                          ),
                          hint: DateFormat('d MMM', dateLoc)
                              .format(peakExpenseDay.day),
                          accent: AppTheme.expenseColor(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatTileBox(
                          label: context.tr('Прогноз/мес', 'Month pace'),
                          value: formatMaskedAmount(
                            projectedMonthExpense,
                            hidden: privacyHidden,
                            omitZeroDecimals: true,
                          ),
                          hint: context.tr(
                            'трат: $activeExpenseDays дн.',
                            '$activeExpenseDays spend days',
                          ),
                          accent: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (!hasAnyFlow)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        context.tr(
                          'Нет операций за месяц для построения графика',
                          'No entries this month to plot',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 184,
                    child: BarChart(
                      BarChartData(
                        minY: barMinY,
                        maxY: barMaxY,
                        alignment: BarChartAlignment.spaceAround,
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            if (isDiverging)
                              HorizontalLine(
                                y: 0,
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.9),
                                strokeWidth: 1.1,
                              ),
                            if (showAvgLine)
                              HorizontalLine(
                                y: isDiverging
                                    ? -avgDailyExpMajor
                                    : avgDailyExpMajor,
                                color: AppTheme.expenseColor(context)
                                    .withValues(alpha: 0.55),
                                strokeWidth: 1.1,
                                dashArray: const [5, 4],
                                label: HorizontalLineLabel(
                                  show: true,
                                  alignment: isDiverging
                                      ? Alignment.bottomRight
                                      : Alignment.topRight,
                                  padding: const EdgeInsets.only(right: 4),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.expenseColor(context),
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                  labelResolver: (_) => context.tr(
                                    'ср. ${formatMaskedAmount(widget.averageDailyExpense, hidden: privacyHidden, omitZeroDecimals: true)}',
                                    'avg ${formatMaskedAmount(widget.averageDailyExpense, hidden: privacyHidden, omitZeroDecimals: true)}',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            getTooltipColor: (_) =>
                                theme.colorScheme.inverseSurface,
                            getTooltipItem: (group, groupIdx, rod, rodIdx) {
                              final safeIdx =
                                  group.x.clamp(0, dailyCashflow.length - 1);
                              final day = dailyCashflow[safeIdx];
                              final inc = formatMaskedAmount(
                                Money(
                                  minorUnits: day.incomeMinor,
                                  currency: baseCurrency,
                                ),
                                hidden: privacyHidden,
                                omitZeroDecimals: true,
                              );
                              final exp = formatMaskedAmount(
                                Money(
                                  minorUnits: day.expenseMinor,
                                  currency: baseCurrency,
                                ),
                                hidden: privacyHidden,
                                omitZeroDecimals: true,
                              );
                              final dateStr =
                                  DateFormat('d MMM', dateLoc).format(day.day);
                              final body = switch (_barFilter) {
                                _DailyChartFilter.all => '$dateStr\n+$inc\n−$exp',
                                _DailyChartFilter.expense => '$dateStr\n−$exp',
                                _DailyChartFilter.income => '$dateStr\n+$inc',
                              };
                              return BarTooltipItem(
                                body,
                                TextStyle(
                                  color: theme.colorScheme.onInverseSurface,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              );
                            },
                          ),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.3),
                            strokeWidth: 1,
                            dashArray: const [4, 4],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 22,
                              interval: 1,
                              getTitlesWidget: (val, meta) {
                                if (val != val.roundToDouble()) {
                                  return const SizedBox.shrink();
                                }
                                final dayNum = val.toInt() + 1;
                                final total = dailyCashflow.length;
                                final show = dayNum == 1 ||
                                    dayNum == total ||
                                    (dayNum % 5 == 0 && total - dayNum >= 2);
                                if (!show) return const SizedBox.shrink();
                                return SideTitleWidget(
                                  meta: meta,
                                  space: 4,
                                  child: Text(
                                    '$dayNum',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(fontSize: 10),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < dailyCashflow.length; i++)
                            BarChartGroupData(
                              x: i,
                              barsSpace: 1.5,
                              barRods: _buildRodsForDay(
                                context,
                                dailyCashflow[i],
                                baseCurrency,
                                dailyCashflow.length,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasAnyFlow && activeSpots.length > 1) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _showExpenseTrend
                              ? context.tr(
                                  'Тренд расходов за месяц',
                                  'Monthly Spending Trend',
                                )
                              : context.tr(
                                  'Кривая накопленного потока',
                                  'Cumulative Cashflow Curve',
                                ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: trendAccent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          formatMaskedAmount(
                            endingValue,
                            hidden: privacyHidden,
                            showPlusSign: !_showExpenseTrend,
                            omitZeroDecimals: true,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: trendAccent,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppleSlidingToggle<bool>(
                    compact: true,
                    segments: [
                      (
                        value: false,
                        label: context.tr('Чистый поток', 'Net flow'),
                        icon: null,
                      ),
                      (
                        value: true,
                        label: context.tr('Накопл. расход', 'Spend trend'),
                        icon: null,
                      ),
                    ],
                    selected: _showExpenseTrend,
                    onChanged: (v) => setState(() => _showExpenseTrend = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 158,
                    child: LineChart(
                      LineChartData(
                        minY: activeMinY,
                        maxY: activeMaxY,
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            if (!_showExpenseTrend)
                              HorizontalLine(
                                y: 0,
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.7),
                                strokeWidth: 1,
                              ),
                            if (_showExpenseTrend && overallLimitMajor != null)
                              HorizontalLine(
                                y: overallLimitMajor,
                                color: const Color(0xFFD97706)
                                    .withValues(alpha: 0.8),
                                strokeWidth: 1.5,
                                dashArray: const [6, 4],
                                label: HorizontalLineLabel(
                                  show: true,
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.only(right: 4),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFD97706),
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                  labelResolver: (_) => context.tr(
                                    'лимит ${formatMaskedAmount(widget.overallBudgetLimit!, hidden: privacyHidden, omitZeroDecimals: true)}',
                                    'limit ${formatMaskedAmount(widget.overallBudgetLimit!, hidden: privacyHidden, omitZeroDecimals: true)}',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.28),
                            strokeWidth: 1,
                            dashArray: const [4, 4],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 22,
                              interval: 1,
                              getTitlesWidget: (val, meta) {
                                if (val != val.roundToDouble()) {
                                  return const SizedBox.shrink();
                                }
                                final dayNum = val.toInt() + 1;
                                final total = dailyCashflow.length;
                                final show = dayNum == 1 ||
                                    dayNum == 10 ||
                                    dayNum == 20 ||
                                    dayNum == total;
                                if (!show) return const SizedBox.shrink();
                                return SideTitleWidget(
                                  meta: meta,
                                  space: 4,
                                  child: Text(
                                    '$dayNum',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(fontSize: 10),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            getTooltipColor: (_) =>
                                theme.colorScheme.inverseSurface,
                            getTooltipItems: (spots) => spots.map((s) {
                              final safeIdx = s.x
                                  .round()
                                  .clamp(0, dailyCashflow.length - 1);
                              final day = dailyCashflow[safeIdx].day;
                              final minor = _showExpenseTrend
                                  ? expMinorByIndex[safeIdx]
                                  : netMinorByIndex[safeIdx];
                              final formatted = formatMaskedAmount(
                                Money(minorUnits: minor, currency: baseCurrency),
                                hidden: privacyHidden,
                                showPlusSign: !_showExpenseTrend,
                                omitZeroDecimals: true,
                              );
                              return LineTooltipItem(
                                '${DateFormat('d MMM', dateLoc).format(day)}: $formatted',
                                TextStyle(
                                  color: theme.colorScheme.onInverseSurface,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: activeSpots,
                            isCurved: true,
                            preventCurveOverShooting: true,
                            color: trendAccent,
                            barWidth: 2.6,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  trendAccent.withValues(alpha: 0.24),
                                  trendAccent.withValues(alpha: 0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<BarChartRodData> _buildRodsForDay(
    BuildContext context,
    DailyCashflowPoint day,
    Currency currency,
    int totalDays,
  ) {
    final singleWidth = totalDays > 24 ? 6.0 : 8.0;
    final divergingWidth = totalDays > 24 ? 4.4 : 6.0;
    switch (_barFilter) {
      case _DailyChartFilter.all:
        return [
          BarChartRodData(
            fromY: 0,
            toY: day.incomeMinor / currency.minorFactor,
            color: AppTheme.incomeColor(context),
            width: divergingWidth,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
          BarChartRodData(
            fromY: 0,
            toY: day.expenseMinor == 0
                ? 0.0
                : -(day.expenseMinor / currency.minorFactor),
            color: AppTheme.expenseColor(context),
            width: divergingWidth,
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(3)),
          ),
        ];
      case _DailyChartFilter.expense:
        return [
          BarChartRodData(
            toY: day.expenseMinor / currency.minorFactor,
            color: AppTheme.expenseColor(context),
            width: singleWidth,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(3.5)),
          ),
        ];
      case _DailyChartFilter.income:
        return [
          BarChartRodData(
            toY: day.incomeMinor / currency.minorFactor,
            color: AppTheme.incomeColor(context),
            width: singleWidth,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(3.5)),
          ),
        ];
    }
  }
}
