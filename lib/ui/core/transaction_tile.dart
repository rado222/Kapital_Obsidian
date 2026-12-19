import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    required this.transaction,
    required this.accountsMap,
    required this.categoriesMap,
    required this.baseCurrency,
    super.key,
  });

  final FinancialTransaction transaction;
  final Map<String, Account> accountsMap;
  final Map<String, Category> categoriesMap;
  final Currency baseCurrency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rateTable = ref.watch(exchangeRateTableProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final sourceAcc = accountsMap[transaction.accountId];
    final destAcc = transaction.destinationAccountId == null
        ? null
        : accountsMap[transaction.destinationAccountId!];
    final category = transaction.categoryId == null
        ? null
        : categoriesMap[transaction.categoryId!];
    final client = transaction.clientId == null
        ? null
        : clients.where((c) => c.id == transaction.clientId).firstOrNull;

    final isTransfer = transaction.kind == TransactionKind.transfer;
    final isIncome = transaction.kind == TransactionKind.income;

    final Color accentColor;
    final IconData iconData;
    final String title;
    final String subtitle;
    final String primaryAmountText;

    if (isTransfer) {
      accentColor = AppTheme.transferColor(context);
      iconData = Icons.swap_horiz_rounded;
      final fallbackAcc = context.tr('Счёт', 'Wallet');
      title =
          '${sourceAcc?.name ?? fallbackAcc} → ${destAcc?.name ?? fallbackAcc}';
      subtitle = transaction.note ??
          context.tr('Перевод между счетами', 'Wallet transfer');
      final destAmt = transaction.destinationAmount;
      if (destAmt != null &&
          destAmt.currency.code != transaction.currency.code) {
        primaryAmountText =
            '${formatMaskedAmount(transaction.amount, hidden: privacyHidden)} → ${formatMaskedAmount(destAmt, hidden: privacyHidden)}';
      } else {
        primaryAmountText = formatMaskedAmount(
          transaction.amount,
          hidden: privacyHidden,
        );
      }
    } else {
      accentColor = isIncome
          ? AppTheme.incomeColor(context)
          : AppTheme.expenseColor(context);
      iconData = AppIcons.byKey(category?.iconKey ?? 'more');
      final catName = category != null
          ? localizedCategoryName(context, category)
          : (isIncome ? context.tr('Доход', 'Income') : context.tr('Расход', 'Expense'));
      title = client != null ? '${client.name} • $catName' : catName;
      final parts = <String>[
        if (sourceAcc != null) sourceAcc.name,
        FriendlyTime.formatDateTime(context, transaction.occurredAt),
        if (transaction.note != null && transaction.note!.isNotEmpty)
          transaction.note!,
      ];
      subtitle = parts.join(' • ');
      final signed = isIncome ? transaction.amount : -transaction.amount;
      primaryAmountText = formatMaskedAmount(
        signed,
        hidden: privacyHidden,
        showPlusSign: true,
      );
    }

    final showConvertedHint =
        !isTransfer && transaction.currency.code != baseCurrency.code;
    final convertedText = showConvertedHint
        ? '≈ ${formatMaskedAmount(rateTable.convert(transaction.amount, baseCurrency), hidden: privacyHidden)}'
        : null;

    return Dismissible(
      key: ValueKey('tx_${transaction.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) async {
        await ref
            .read(ledgerRepositoryProvider)
            .deleteTransaction(transaction.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.tr(
                  'Операция удалена, баланс пересчитан',
                  'Transaction deleted, balance recalculated',
                ),
              ),
            ),
          );
        }
      },
      child: ListTile(
        onTap: () => showNewTransactionSheet(
          context,
          existingTransaction: transaction,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: SquircleBadge(
          size: 36,
          radius: 11,
          color: client != null
              ? Color(client.colorArgb)
              : (category != null ? Color(category.colorArgb) : accentColor),
          fillAlpha: 0.14,
          child: client != null
              ? Text(
                  client.initials,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(client.colorArgb),
                  ),
                )
              : Icon(
                  iconData,
                  color: category != null
                      ? Color(category.colorArgb)
                      : accentColor,
                  size: 18,
                ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (client != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Color(client.colorArgb).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  context.tr('Клиент', 'Client'),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(client.colorArgb),
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              primaryAmountText,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: accentColor,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            if (convertedText != null)
              Text(
                convertedText,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
