import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/transaction_tile.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_kpi_card.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

class IncomeSourceLedgerCard extends StatelessWidget {
  const IncomeSourceLedgerCard({
    required this.incomeTransactions,
    required this.showAll,
    required this.clientsMap,
    required this.accountsMap,
    required this.categoriesMap,
    required this.privacyHidden,
    required this.onToggleShowAll,
    super.key,
  });

  final List<FinancialTransaction> incomeTransactions;
  final bool showAll;
  final Map<String, Client> clientsMap;
  final Map<String, Account> accountsMap;
  final Map<String, Category> categoriesMap;
  final bool privacyHidden;
  final VoidCallback onToggleShowAll;

  @override
  Widget build(BuildContext context) {
    if (incomeTransactions.isEmpty) return const SizedBox.shrink();
    final visible =
        showAll ? incomeTransactions : incomeTransactions.take(6).toList();

    return InsetGroupedSection(
      header: context.tr(
        'Детализация пополнений (${incomeTransactions.length})',
        'Income Source Ledger (${incomeTransactions.length})',
      ),
      trailing: incomeTransactions.length > 6
          ? TextButton(
              onPressed: onToggleShowAll,
              child: Text(
                showAll
                    ? context.tr('Свернуть', 'Collapse')
                    : context.tr('Показать все', 'Show all'),
              ),
            )
          : null,
      children: [
        for (final tx in visible)
          _IncomeFeedRow(
            transaction: tx,
            client: tx.clientId == null ? null : clientsMap[tx.clientId!],
            account: accountsMap[tx.accountId],
            category: tx.categoryId == null ? null : categoriesMap[tx.categoryId!],
            privacyHidden: privacyHidden,
            onTap: () => showNewTransactionSheet(context, existingTransaction: tx),
          ),
      ],
    );
  }
}

class _IncomeFeedRow extends StatelessWidget {
  const _IncomeFeedRow({
    required this.transaction,
    required this.client,
    required this.account,
    required this.category,
    required this.privacyHidden,
    required this.onTap,
  });

  final FinancialTransaction transaction;
  final Client? client;
  final Account? account;
  final Category? category;
  final bool privacyHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        client != null ? Color(client!.colorArgb) : AppTheme.incomeColor(context);
    final catName = category != null
        ? localizedCategoryName(context, category!)
        : context.tr('Пополнение', 'Income');
    final headline = client != null ? client!.name : catName;

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 17,
        backgroundColor: accent.withValues(alpha: 0.14),
        child: client != null
            ? Text(
                client!.initials,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              )
            : Icon(
                AppIcons.byKey(category?.iconKey ?? 'business'),
                size: 16,
                color: accent,
              ),
      ),
      title: Text(
        headline,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          if (account != null) account!.name,
          FriendlyTime.formatDateTime(context, transaction.occurredAt),
          if (transaction.note != null && transaction.note!.isNotEmpty)
            transaction.note!,
        ].join(' • '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
      trailing: Text(
        formatMaskedAmount(
          transaction.amount,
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
    );
  }
}

Future<void> showClientPaymentsSheet(
  BuildContext context,
  WidgetRef ref, {
  required ClientIncomeShare share,
  required bool allTimeMode,
  required Map<String, Account> accountsMap,
  required Currency baseCurrency,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      final color = Color(share.client.colorArgb);
      return DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) {
          return ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withValues(alpha: 0.16),
                    child: Text(
                      share.client.initials,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          share.client.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${share.amountInBase.format(showPlusSign: true)} • ${share.percentage.toStringAsFixed(1)}% ${sheetCtx.tr('от дохода', 'of income')}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.incomeColor(sheetCtx),
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatTileBox(
                      label: sheetCtx.tr('Оплат', 'Payments'),
                      value: '${share.paymentCount}',
                      hint: allTimeMode
                          ? sheetCtx.tr('за всё время', 'all time')
                          : sheetCtx.tr('за месяц', 'this month'),
                      accent: color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTileBox(
                      label: sheetCtx.tr('Средний чек', 'Avg payment'),
                      value:
                          share.averageCheckInBase.format(omitZeroDecimals: true),
                      hint: sheetCtx.tr('на 1 оплату', 'per payment'),
                      accent: AppTheme.incomeColor(sheetCtx),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InsetGroupedSection(
                header: sheetCtx.tr(
                  'Все поступления от клиента (${share.transactions.length})',
                  'All payments from client (${share.transactions.length})',
                ),
                children: [
                  for (final tx in share.transactions)
                    ListTile(
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        showNewTransactionSheet(
                          context,
                          existingTransaction: tx,
                        );
                      },
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(
                          Icons.payments_rounded,
                          size: 16,
                          color: color,
                        ),
                      ),
                      title: Text(
                        tx.note?.isNotEmpty == true
                            ? tx.note!
                            : sheetCtx.tr('Оплата от клиента', 'Client payment'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        [
                          FriendlyTime.formatDateTime(sheetCtx, tx.occurredAt),
                          if (accountsMap[tx.accountId] != null)
                            accountsMap[tx.accountId]!.name,
                        ].join(' • '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            tx.amount.format(showPlusSign: true),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.incomeColor(sheetCtx),
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                          if (tx.currency.code != baseCurrency.code)
                            Text(
                              '≈ ${ref.read(exchangeRateTableProvider).convert(tx.amount, baseCurrency).format(omitZeroDecimals: true)}',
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
            ],
          );
        },
      );
    },
  );
}

Future<void> showTransactionsDrilldownSheet(
  BuildContext context, {
  required String title,
  required Money total,
  required List<FinancialTransaction> transactions,
  required Map<String, Account> accountsMap,
  required Map<String, Category> categoriesMap,
  required Currency baseCurrency,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      return DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) {
          return ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${sheetCtx.tr('Операций', 'Entries')}: ${transactions.length} • ${total.format()}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(height: 12),
              InsetGroupedSection(
                children: [
                  for (final tx in transactions)
                    TransactionTile(
                      transaction: tx,
                      accountsMap: accountsMap,
                      categoriesMap: categoriesMap,
                      baseCurrency: baseCurrency,
                    ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
}
