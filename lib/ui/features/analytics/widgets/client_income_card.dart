import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/pixel_fx.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_kpi_card.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

class ClientIncomeCard extends StatelessWidget {
  const ClientIncomeCard({
    required this.baseCurrency,
    required this.allTimeMode,
    required this.clientShares,
    required this.clientTotal,
    required this.otherIncome,
    required this.totalIncome,
    required this.nonClientIncomeTxs,
    required this.privacyHidden,
    required this.onToggleAllTime,
    required this.onTapClient,
    required this.onTapOtherIncome,
    this.expectedScheduledTotal,
    this.expectedScheduledCount = 0,
    super.key,
  });

  final Currency baseCurrency;
  final bool allTimeMode;
  final List<ClientIncomeShare> clientShares;
  final Money clientTotal;
  final Money otherIncome;
  final Money totalIncome;
  final List<FinancialTransaction> nonClientIncomeTxs;
  final bool privacyHidden;
  final ValueChanged<bool> onToggleAllTime;
  final ValueChanged<ClientIncomeShare> onTapClient;
  final VoidCallback onTapOtherIncome;
  final Money? expectedScheduledTotal;
  final int expectedScheduledCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalClientPayments = clientShares.fold<int>(
      0,
      (sum, c) => sum + c.paymentCount,
    );
    final avgClientCheck = totalClientPayments > 0
        ? Money(
            minorUnits: clientTotal.minorUnits ~/ totalClientPayments,
            currency: baseCurrency,
          )
        : Money.zero(baseCurrency);
    final clientShareOfIncomePct = totalIncome.minorUnits > 0
        ? (clientTotal.minorUnits / totalIncome.minorUnits) * 100.0
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    context.tr('Доходы по клиентам', 'Client Income'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (clientTotal.isPositive) ...[
                  const SizedBox(width: 6),
                  const PixelFxSprite(kind: PixelFxKind.coin, size: 14),
                ],
              ],
            ),
            Text(
              context.tr(
                'Кто оплатил и откуда складывается доход',
                'Who paid and where income comes from',
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            AppleSlidingToggle<bool>(
              compact: true,
              segments: [
                (
                  value: false,
                  label: context.tr('Месяц', 'Month'),
                  icon: Icons.calendar_today_rounded,
                ),
                (
                  value: true,
                  label: context.tr('Всё время', 'All time'),
                  icon: Icons.all_inclusive_rounded,
                ),
              ],
              selected: allTimeMode,
              onChanged: onToggleAllTime,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatTileBox(
                    label: context.tr('От клиентов', 'From clients'),
                    value: formatMaskedAmount(
                      clientTotal,
                      hidden: privacyHidden,
                      showPlusSign: true,
                      omitZeroDecimals: true,
                    ),
                    hint:
                        '${clientShareOfIncomePct.toStringAsFixed(0)}% ${context.tr('дохода', 'of total')}',
                    accent: AppTheme.incomeColor(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTileBox(
                    label: context.tr('Оплатили', 'Paid by'),
                    value: '${clientShares.length}',
                    hint: context.tr(
                      '$totalClientPayments оплат',
                      '$totalClientPayments payments',
                    ),
                    accent: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTileBox(
                    label: context.tr('Ср. чек', 'Avg check'),
                    value: formatMaskedAmount(
                      avgClientCheck,
                      hidden: privacyHidden,
                      omitZeroDecimals: true,
                    ),
                    hint: context.tr('за визит', 'per payment'),
                    accent: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            if (expectedScheduledCount > 0 &&
                expectedScheduledTotal != null &&
                expectedScheduledTotal!.isPositive) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      size: 17,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Ожидается по записям ($expectedScheduledCount)',
                              'Scheduled revenue ($expectedScheduledCount)',
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            context.tr(
                              'План с фактом: ${formatMaskedAmount(clientTotal + expectedScheduledTotal!, hidden: privacyHidden, omitZeroDecimals: true)}',
                              'Projected total: ${formatMaskedAmount(clientTotal + expectedScheduledTotal!, hidden: privacyHidden, omitZeroDecimals: true)}',
                            ),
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
                    Text(
                      formatMaskedAmount(
                        expectedScheduledTotal!,
                        hidden: privacyHidden,
                        showPlusSign: true,
                        omitZeroDecimals: true,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (totalIncome.minorUnits > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 7,
                  child: Row(
                    children: [
                      if (clientTotal.minorUnits > 0)
                        Expanded(
                          flex: clientTotal.minorUnits,
                          child: Container(
                            color: AppTheme.incomeColor(context),
                          ),
                        ),
                      if (otherIncome.minorUnits > 0)
                        Expanded(
                          flex: otherIncome.minorUnits,
                          child: Container(color: theme.colorScheme.tertiary),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  LegendDot(
                    color: AppTheme.incomeColor(context),
                    label:
                        '${context.tr('Клиенты', 'Clients')}: ${formatMaskedAmount(clientTotal, hidden: privacyHidden, omitZeroDecimals: true)} (${clientShareOfIncomePct.toStringAsFixed(0)}%)',
                  ),
                  if (otherIncome.minorUnits > 0)
                    LegendDot(
                      color: theme.colorScheme.tertiary,
                      label:
                          '${context.tr('Прочие доходы', 'Other income')}: ${formatMaskedAmount(otherIncome, hidden: privacyHidden, omitZeroDecimals: true)} (${(100 - clientShareOfIncomePct).clamp(0, 100).toStringAsFixed(0)}%)',
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (clientShares.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryGroupedSurface(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Оплат с привязкой к клиенту за этот период нет. Когда нажмёте «Оплатил» у клиента или выберете клиента в доходе, здесь появится полная разбивка.',
                          'No client-attributed payments in this period yet. Tap Paid on a booking or pick a client on income to see the breakdown.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final share in clientShares)
                _ClientIncomeShareRow(
                  share: share,
                  privacyHidden: privacyHidden,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTapClient(share);
                  },
                ),
            if (nonClientIncomeTxs.isNotEmpty) ...[
              const Divider(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTapOtherIncome,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor:
                            theme.colorScheme.tertiary.withValues(alpha: 0.16),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 13,
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr(
                            'Прочие поступления без клиента (${nonClientIncomeTxs.length})',
                            'Other non-client income (${nonClientIncomeTxs.length})',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        formatMaskedAmount(
                          otherIncome,
                          hidden: privacyHidden,
                          showPlusSign: true,
                          omitZeroDecimals: true,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.tertiary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded, size: 16),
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
}

class _ClientIncomeShareRow extends StatelessWidget {
  const _ClientIncomeShareRow({
    required this.share,
    required this.privacyHidden,
    required this.onTap,
  });

  final ClientIncomeShare share;
  final bool privacyHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(share.client.colorArgb);
    final lastDate = share.lastPaymentAt != null
        ? FriendlyTime.formatVisitAgo(context, share.lastPaymentAt!)
        : null;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: color.withValues(alpha: 0.16),
                  child: Text(
                    share.client.initials,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        share.client.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        [
                          context.tr(
                            '${share.paymentCount} опл.',
                            '${share.paymentCount} pmt',
                          ),
                          '${context.tr('ср.', 'avg')} ${formatMaskedAmount(share.averageCheckInBase, hidden: privacyHidden, omitZeroDecimals: true)}',
                          ?lastDate,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMaskedAmount(
                        share.amountInBase,
                        hidden: privacyHidden,
                        showPlusSign: true,
                        omitZeroDecimals: true,
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.incomeColor(context),
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    Text(
                      '${share.percentage.toStringAsFixed(0)}% ${context.tr('дохода', 'share')}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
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
