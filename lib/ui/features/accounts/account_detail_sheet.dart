import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/core/transaction_tile.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

enum _CardHistoryFilter { all, outgoing, incoming }

Future<void> showAccountDetailSheet(
  BuildContext context, {
  required Account account,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _AccountDetailSheet(initialAccount: account),
  );
}

class _AccountDetailSheet extends ConsumerStatefulWidget {
  const _AccountDetailSheet({required this.initialAccount});

  final Account initialAccount;

  @override
  ConsumerState<_AccountDetailSheet> createState() =>
      _AccountDetailSheetState();
}

class _AccountDetailSheetState extends ConsumerState<_AccountDetailSheet> {
  _CardHistoryFilter _filter = _CardHistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final liveAcc =
        allAccounts.where((a) => a.id == widget.initialAccount.id).firstOrNull ??
            widget.initialAccount;
    final allTxs = ref.watch(allTransactionsForClientsProvider).value ??
        const <FinancialTransaction>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final rateTable = ref.watch(exchangeRateTableProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final accountSkins =
        ref.watch(accountSkinsProvider).value ?? const <String, String>{};
    final skin = CardSkinCatalog.byId(accountSkins[liveAcc.id]);
    final customSkinPath =
        CardSkinCatalog.customFilePath(accountSkins[liveAcc.id]);
    final theme = Theme.of(context);

    final accountsMap = {for (final a in allAccounts) a.id: a};
    final categoriesMap = {for (final c in categories) c.id: c};

    final cardTxs = allTxs
        .where(
          (tx) =>
              tx.accountId == liveAcc.id ||
              tx.destinationAccountId == liveAcc.id,
        )
        .toList();

    var incomingMinor = 0;
    var outgoingMinor = 0;
    for (final tx in cardTxs) {
      if (tx.kind == TransactionKind.income && tx.accountId == liveAcc.id) {
        incomingMinor += tx.amountMinor;
      } else if (tx.kind == TransactionKind.expense &&
          tx.accountId == liveAcc.id) {
        outgoingMinor += tx.amountMinor;
      } else if (tx.kind == TransactionKind.transfer) {
        if (tx.destinationAccountId == liveAcc.id) {
          incomingMinor += tx.destinationAmountMinor ?? tx.amountMinor;
        } else if (tx.accountId == liveAcc.id) {
          outgoingMinor += tx.amountMinor;
        }
      }
    }

    final incomingMoney = Money(
      minorUnits: incomingMinor,
      currency: liveAcc.currency,
    );
    final outgoingMoney = Money(
      minorUnits: outgoingMinor,
      currency: liveAcc.currency,
    );

    final filtered = cardTxs.where((tx) {
      return switch (_filter) {
        _CardHistoryFilter.all => true,
        _CardHistoryFilter.outgoing => (tx.kind == TransactionKind.expense &&
                tx.accountId == liveAcc.id) ||
            (tx.kind == TransactionKind.transfer && tx.accountId == liveAcc.id),
        _CardHistoryFilter.incoming => (tx.kind == TransactionKind.income &&
                tx.accountId == liveAcc.id) ||
            (tx.kind == TransactionKind.transfer &&
                tx.destinationAccountId == liveAcc.id),
      };
    }).toList();

    final convertedText = liveAcc.currency.code == baseCurrency.code
        ? null
        : formatMaskedAmount(
            rateTable.convert(liveAcc.balance, baseCurrency),
            hidden: privacyHidden,
          );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.80,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      builder: (sheetCtx, scrollController) => ListView(
        controller: scrollController,
        physics: AppTheme.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          TactileGradientCard(
            borderRadius: 22,
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            skin: skin,
            customSkinPath: customSkinPath,
            showFxBadge: skin != null || customSkinPath != null,
            colors: [
              Color(liveAcc.colorArgb),
              Color.lerp(Color(liveAcc.colorArgb), Colors.black, 0.34)!,
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      AppIcons.byKey(liveAcc.iconKey),
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        liveAcc.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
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
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        liveAcc.currency.code,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('Изменить счёт', 'Edit wallet'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        showAccountEditorSheet(context, existing: liveAcc);
                      },
                      icon: const Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  formatMaskedAmount(liveAcc.balance, hidden: privacyHidden),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                if (convertedText != null)
                  Text(
                    '≈ $convertedText',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GlassActionPill(
                        icon: Icons.arrow_upward_rounded,
                        label: TransactionKind.expense.label(context.isEn),
                        onTap: () => showNewTransactionSheet(
                          context,
                          initialKind: TransactionKind.expense,
                          initialAccountId: liveAcc.id,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassActionPill(
                        icon: Icons.arrow_downward_rounded,
                        label: context.l10n.income,
                        onTap: () => showNewTransactionSheet(
                          context,
                          initialKind: TransactionKind.income,
                          initialAccountId: liveAcc.id,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassActionPill(
                        icon: Icons.swap_horiz_rounded,
                        label: context.l10n.transfer,
                        onTap: () => showNewTransactionSheet(
                          context,
                          initialKind: TransactionKind.transfer,
                          initialAccountId: liveAcc.id,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _FlowMiniCard(
                  label: context.tr('Пополнения', 'Incoming'),
                  value: formatMaskedAmount(
                    incomingMoney,
                    hidden: privacyHidden,
                    showPlusSign: true,
                    omitZeroDecimals: true,
                  ),
                  color: AppTheme.incomeColor(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FlowMiniCard(
                  label: context.tr('Расходы', 'Spent'),
                  value: formatMaskedAmount(
                    -outgoingMoney,
                    hidden: privacyHidden,
                    omitZeroDecimals: true,
                  ),
                  color: AppTheme.expenseColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppleSlidingToggle<_CardHistoryFilter>(
            compact: true,
            selected: _filter,
            segments: [
              (
                value: _CardHistoryFilter.all,
                label: context.tr(
                  'Все (${cardTxs.length})',
                  'All (${cardTxs.length})',
                ),
                icon: null,
              ),
              (
                value: _CardHistoryFilter.outgoing,
                label: context.tr('Расходы', 'Spent'),
                icon: null,
              ),
              (
                value: _CardHistoryFilter.incoming,
                label: context.tr('Пополнения', 'Income'),
                icon: null,
              ),
            ],
            onChanged: (val) => setState(() => _filter = val),
          ),
          const SizedBox(height: 12),
          InsetGroupedSection(
            header: context.tr(
              'История по счёту «${liveAcc.name}»',
              '${liveAcc.name} History',
            ),
            trailing: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/overview/transactions?accountId=${liveAcc.id}');
              },
              child: Text(context.tr('Весь журнал →', 'Full ledger →')),
            ),
            children: filtered.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 24,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.tr(
                                'Операций по этому счёту пока нет — нажмите «Расход» или «Доход» выше.',
                                'No transactions on this wallet yet — tap Expense or Income above.',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]
                : [
                    for (final tx in filtered)
                      TransactionTile(
                        transaction: tx,
                        accountsMap: accountsMap,
                        categoriesMap: categoriesMap,
                        baseCurrency: baseCurrency,
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _FlowMiniCard extends StatelessWidget {
  const _FlowMiniCard({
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
