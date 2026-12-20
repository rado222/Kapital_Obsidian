import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

/// Displays monthly net business profit and estimated self-employed tax reserve
/// (e.g. Russian NPD 4% / 6%) with 1-tap rate presets.
class BusinessTaxCard extends StatelessWidget {
  const BusinessTaxCard({
    super.key,
    required this.summary,
    required this.privacyHidden,
    required this.onSelectTaxRateBps,
    this.onExportPdf,
    this.onExportCsv,
  });

  final BusinessTaxSummary summary;
  final bool privacyHidden;
  final ValueChanged<int> onSelectTaxRateBps;
  final VoidCallback? onExportPdf;
  final VoidCallback? onExportCsv;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositiveNet = summary.netProfitAfterTax.minorUnits >= 0;
    final netColor = isPositiveNet
        ? AppTheme.incomeColor(context)
        : AppTheme.expenseColor(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.business_center_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      'Чистая прибыль и налог НПД',
                      'Business Net Profit & Tax',
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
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
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    summary.formattedRatePercent,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: context.tr('Выручка', 'Revenue'),
                    value: formatMaskedAmount(
                      summary.grossRevenue,
                      hidden: privacyHidden,
                      showPlusSign: true,
                    ),
                    color: AppTheme.incomeColor(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    label: context.tr('Расходы', 'Expenses'),
                    value: formatMaskedAmount(
                      summary.businessExpenses,
                      hidden: privacyHidden,
                    ),
                    color: AppTheme.expenseColor(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    label: context.tr(
                      'Налог (${summary.formattedRatePercent})',
                      'Tax (${summary.formattedRatePercent})',
                    ),
                    value: formatMaskedAmount(
                      summary.estimatedTax,
                      hidden: privacyHidden,
                    ),
                    color: const Color(0xFFD97706),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.secondaryGroupedSurface(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.hairlineColor(context)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'Чистая прибыль после налога',
                        'Net profit after tax',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatMaskedAmount(
                      summary.netProfitAfterTax,
                      hidden: privacyHidden,
                      showPlusSign: isPositiveNet,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: netColor,
                      fontWeight: FontWeight.w900,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  context.tr('Ставка:', 'Rate:'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (final bps in ComputeBusinessTaxUseCase.presetRatesBps)
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      bps == 0
                          ? context.tr('Без налога', '0%')
                          : '${bps ~/ 100}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    selected: summary.taxRateBps == bps,
                    onSelected: (_) {
                      unawaited(HapticFeedback.selectionClick());
                      onSelectTaxRateBps(bps);
                    },
                  ),
              ],
            ),
            if (onExportPdf != null || onExportCsv != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (onExportPdf != null)
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: () {
                          unawaited(HapticFeedback.lightImpact());
                          onExportPdf!();
                        },
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.tr('PDF для налоговой', 'Tax PDF Report'),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                  if (onExportPdf != null && onExportCsv != null)
                    const SizedBox(width: 8),
                  if (onExportCsv != null)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        onExportCsv!();
                      },
                      icon: const Icon(Icons.table_chart_outlined, size: 16),
                      label: const Text('CSV'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.secondaryGroupedSurface(context),
        borderRadius: BorderRadius.circular(11),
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
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
