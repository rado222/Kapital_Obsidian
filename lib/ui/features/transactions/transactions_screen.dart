import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/use_cases/transaction_purpose_filter.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/core/transaction_tile.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

enum _TransactionPurposeFilter { all, personal, business }

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({this.initialAccountId, super.key});

  final String? initialAccountId;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  TransactionKind? _kindFilter;
  _TransactionPurposeFilter _purposeFilter = _TransactionPurposeFilter.all;
  String? _accountIdFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _accountIdFilter = widget.initialAccountId;
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(recentTransactionsProvider);
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final activeAccounts = allAccounts.where((a) => !a.isArchived).toList();
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final privacyHidden = ref.watch(privacyModeProvider);
    final accountPurposes =
        ref.watch(accountPurposesProvider).value ??
            const <String, AccountPurpose>{};
    final selectedPurpose = switch (_purposeFilter) {
      _TransactionPurposeFilter.all => null,
      _TransactionPurposeFilter.personal => AccountPurpose.personal,
      _TransactionPurposeFilter.business => AccountPurpose.business,
    };
    final theme = Theme.of(context);

    final accountsMap = {for (final a in allAccounts) a.id: a};
    final categoriesMap = {for (final c in categories) c.id: c};
    final clientsMap = {for (final c in clients) c.id: c};
    final selectedAcc = _accountIdFilter == null
        ? null
        : accountsMap[_accountIdFilter];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Журнал операций', 'Transactions Ledger'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          SettingsActionButton(onTap: () => context.push('/settings')),
          CompactCurrencyChip(
            currency: baseCurrency,
            onTap: () => showCurrencySwitcherSheet(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: context.tr(
                      'Поиск по клиенту, категории, счёту или заметке...',
                      'Search by client, category, wallet, or note...',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_TransactionPurposeFilter>(
                    segments: [
                      ButtonSegment(
                        value: _TransactionPurposeFilter.all,
                        label: Text(context.tr('Все', 'All')),
                      ),
                      ButtonSegment(
                        value: _TransactionPurposeFilter.personal,
                        label: Text(context.tr('Личное', 'Personal')),
                        icon: const Icon(Icons.person_outline_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: _TransactionPurposeFilter.business,
                        label: Text(context.tr('Бизнес', 'Business')),
                        icon: const Icon(
                          Icons.business_center_outlined,
                          size: 16,
                        ),
                      ),
                    ],
                    selected: {_purposeFilter},
                    onSelectionChanged: (selection) => setState(
                      () => _purposeFilter = selection.first,
                    ),
                  ),
                ),
              ),
              if (selectedPurpose != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Text(
                    context.tr(
                      'Переводы между личными и бизнес-счетами видны в обоих разделах.',
                      'Transfers between personal and business wallets appear in both views.',
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    FilterChip(
                      selected: _kindFilter == null,
                      label: Text(context.tr('Все', 'All')),
                      onSelected: (_) => setState(() => _kindFilter = null),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      selected: _kindFilter == TransactionKind.expense,
                      label: Text(context.l10n.expenses),
                      onSelected: (_) => setState(
                        () => _kindFilter = TransactionKind.expense,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      selected: _kindFilter == TransactionKind.income,
                      label: Text(context.l10n.income),
                      onSelected: (_) => setState(
                        () => _kindFilter = TransactionKind.income,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      selected: _kindFilter == TransactionKind.transfer,
                      label: Text(context.tr('Переводы', 'Transfers')),
                      onSelected: (_) => setState(
                        () => _kindFilter = TransactionKind.transfer,
                      ),
                    ),
                  ],
                ),
              ),
              if (activeAccounts.isNotEmpty) ...[
                const SizedBox(height: 6),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        selected: _accountIdFilter == null,
                        label: Text(context.tr('Все карты', 'All wallets')),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _accountIdFilter = null);
                        },
                      ),
                      for (final acc in activeAccounts) ...[
                        const SizedBox(width: 8),
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          selected: _accountIdFilter == acc.id,
                          avatar: CircleAvatar(
                            backgroundColor: Color(acc.colorArgb),
                            radius: 6,
                          ),
                          label: Text(acc.name),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _accountIdFilter =
                                  _accountIdFilter == acc.id ? null : acc.id,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (selectedAcc != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: Color(selectedAcc.colorArgb).withValues(alpha: 0.12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(selectedAcc.colorArgb),
                            child: Icon(
                              AppIcons.byKey(selectedAcc.iconKey),
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedAcc.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  formatMaskedAmount(
                                    selectedAcc.balance,
                                    hidden: privacyHidden,
                                  ),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => showNewTransactionSheet(
                              context,
                              initialKind: TransactionKind.expense,
                              initialAccountId: selectedAcc.id,
                            ),
                            icon: const Icon(Icons.arrow_upward_rounded, size: 15),
                            label: Text(
                              TransactionKind.expense.label(context.isEn),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Expanded(
                child: txAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text('${context.tr('Ошибка', 'Error')}: $e'),
                  ),
                  data: (items) {
                    final filtered = items.where((tx) {
                      if (selectedPurpose != null &&
                          !transactionBelongsToPurpose(
                            transaction: tx,
                            purpose: selectedPurpose,
                            accountPurposes: accountPurposes,
                          )) {
                        return false;
                      }
                      if (_accountIdFilter != null &&
                          tx.accountId != _accountIdFilter &&
                          tx.destinationAccountId != _accountIdFilter) {
                        return false;
                      }
                      if (_kindFilter != null && tx.kind != _kindFilter) {
                        return false;
                      }
                      if (_searchQuery.isEmpty) return true;
                      final cat = categoriesMap[tx.categoryId];
                      final catName = cat == null
                          ? ''
                          : localizedCategoryName(context, cat);
                      final clientName = tx.clientId == null
                          ? ''
                          : (clientsMap[tx.clientId]?.name ?? '');
                      final accName = accountsMap[tx.accountId]?.name ?? '';
                      final destName = tx.destinationAccountId == null
                          ? ''
                          : (accountsMap[tx.destinationAccountId]?.name ?? '');
                      final note = tx.note ?? '';
                      return catName.toLowerCase().contains(_searchQuery) ||
                          clientName.toLowerCase().contains(_searchQuery) ||
                          accName.toLowerCase().contains(_searchQuery) ||
                          destName.toLowerCase().contains(_searchQuery) ||
                          note.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          context.tr(
                            'Подходящих операций не найдено',
                            'No matching transactions found',
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      physics: AppTheme.scrollPhysics,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) => Card(
                        margin: EdgeInsets.zero,
                        child: TransactionTile(
                          transaction: filtered[index],
                          accountsMap: accountsMap,
                          categoriesMap: categoriesMap,
                          baseCurrency: baseCurrency,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
