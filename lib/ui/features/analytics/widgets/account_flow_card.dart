import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';

/// Per-wallet monthly inflow, outflow, net flow, and revenue share breakdown.
class AccountFlowCard extends StatelessWidget {
  const AccountFlowCard({
    required this.accountFlows,
    required this.privacyHidden,
    required this.onInspectAccount,
    super.key,
  });

  final List<AccountFlowSummary> accountFlows;
  final bool privacyHidden;
  final ValueChanged<AccountFlowSummary> onInspectAccount;

  @override
  Widget build(BuildContext context) {
    if (accountFlows.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final hasIncomeShare =
        accountFlows.any((a) => a.incomeInBase.minorUnits > 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('По кошелькам за месяц', 'By Wallet This Month'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              context.tr(
                'Приход, расход и доля выручки по каждому счёту',
                'Inflow, outflow, and revenue share per wallet',
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (hasIncomeShare && accountFlows.length > 1) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 7,
                  child: Row(
                    children: [
                      for (final item in accountFlows)
                        if (item.incomeInBase.minorUnits > 0)
                          Expanded(
                            flex: item.incomeInBase.minorUnits,
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 0.5),
                              color: Color(item.account.colorArgb),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (var i = 0; i < accountFlows.length; i++) ...[
              if (i > 0) const Divider(height: 14),
              _AccountFlowRow(
                flow: accountFlows[i],
                privacyHidden: privacyHidden,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onInspectAccount(accountFlows[i]);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountFlowRow extends StatelessWidget {
  const _AccountFlowRow({
    required this.flow,
    required this.privacyHidden,
    required this.onTap,
  });

  final AccountFlowSummary flow;
  final bool privacyHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accColor = Color(flow.account.colorArgb);
    final netColor = flow.netInBase.isNegative
        ? AppTheme.expenseColor(context)
        : (flow.netInBase.isPositive
            ? AppTheme.incomeColor(context)
            : theme.colorScheme.onSurfaceVariant);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            SquircleBadge(
              size: 34,
              radius: 10,
              color: accColor,
              child: Icon(
                AppIcons.byKey(flow.account.iconKey),
                size: 17,
                color: accColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          flow.account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (flow.incomeSharePercent >= 1) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: accColor.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            '${flow.incomeSharePercent.toStringAsFixed(0)}% ${context.tr('выр.', 'rev.')}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: accColor,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
<<<<<<< HEAD
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
=======
                  Row(
                    children: [
                      Flexible(
                        child: Text(
>>>>>>> 95693041c9b8b754ff3baef268a675998e06c315
                          formatMaskedAmount(
                            flow.incomeInBase,
                            hidden: privacyHidden,
                            showPlusSign: true,
                            omitZeroDecimals: true,
                          ),
<<<<<<< HEAD
=======
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
>>>>>>> 95693041c9b8b754ff3baef268a675998e06c315
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.incomeColor(context),
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
<<<<<<< HEAD
                        ),
                        Text(
                          ' • ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
=======
>>>>>>> 95693041c9b8b754ff3baef268a675998e06c315
                        ),
                        Text(
                          privacyHidden
                              ? '•••• ${flow.expenseInBase.currency.symbol}'
                              : (flow.expenseInBase.isZero
                                  ? flow.expenseInBase
                                      .format(omitZeroDecimals: true)
                                  : (-flow.expenseInBase)
                                      .format(omitZeroDecimals: true)),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.expenseColor(context),
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
<<<<<<< HEAD
                      ],
                    ),
=======
                      ),
                      Flexible(
                        child: Text(
                          privacyHidden
                              ? '•••• ${flow.expenseInBase.currency.symbol}'
                              : (flow.expenseInBase.isZero
                                  ? flow.expenseInBase
                                      .format(omitZeroDecimals: true)
                                  : (-flow.expenseInBase)
                                      .format(omitZeroDecimals: true)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.expenseColor(context),
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
>>>>>>> 95693041c9b8b754ff3baef268a675998e06c315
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
                    flow.netInBase,
                    hidden: privacyHidden,
                    showPlusSign: true,
                    omitZeroDecimals: true,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: netColor,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                Text(
                  context.tr(
                    '${flow.transactionCount} оп.',
                    '${flow.transactionCount} ops',
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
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
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
