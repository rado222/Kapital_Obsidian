import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/accounts/account_detail_sheet.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

enum _AccountPurposeFilter { all, personal, business }

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  _AccountPurposeFilter _selectedFilter = _AccountPurposeFilter.all;

  @override
  Widget build(BuildContext context) {
    final allAccountsAsync = ref.watch(allAccountsProvider);
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final rateTable = ref.watch(exchangeRateTableProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final accountSkins =
        ref.watch(accountSkinsProvider).value ?? const <String, String>{};
    final accountPurposes =
        ref.watch(accountPurposesProvider).value ?? const <String, AccountPurpose>{};
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Кошельки и банки', 'Wallets & Banks'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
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
          child: allAccountsAsync.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Text('${context.tr('Ошибка', 'Error')}: $e'),
            ),
            data: (allAccounts) {
              final activeAll =
                  allAccounts.where((a) => !a.isArchived).toList();
              final archivedAll =
                  allAccounts.where((a) => a.isArchived).toList();
              bool matchesPurpose(Account a) {
                final purpose = accountPurposes[a.id] ?? AccountPurpose.personal;
                return switch (_selectedFilter) {
                  _AccountPurposeFilter.all => true,
                  _AccountPurposeFilter.personal =>
                    purpose == AccountPurpose.personal,
                  _AccountPurposeFilter.business =>
                    purpose == AccountPurpose.business,
                };
              }
              final active = activeAll.where(matchesPurpose).toList();
              final archived = archivedAll.where(matchesPurpose).toList();
              var personalTotal = Money.zero(baseCurrency);
              var businessTotal = Money.zero(baseCurrency);
              for (final acc in activeAll) {
                if (!acc.includeInTotal) continue;
                final converted = rateTable.convert(acc.balance, baseCurrency);
                if ((accountPurposes[acc.id] ?? AccountPurpose.personal) ==
                    AccountPurpose.business) {
                  businessTotal += converted;
                } else {
                  personalTotal += converted;
                }
              }
              var totalIncluded = Money.zero(baseCurrency);
              for (final acc in active) {
                if (acc.includeInTotal) {
                  totalIncluded += rateTable.convert(acc.balance, baseCurrency);
                }
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final useTwoColumns = constraints.maxWidth >= 600;
                  return ListView(
                    physics: AppTheme.scrollPhysics,
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 104),
                    children: [
                      if (activeAll.isNotEmpty) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  context.tr(
                                    'Раздельный капитал',
                                    'Separate net worth',
                                  ),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _PurposeBalance(
                                        label: context.tr('Личный', 'Personal'),
                                        amount: personalTotal,
                                        hidden: privacyHidden,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _PurposeBalance(
                                        label: context.tr('Бизнес', 'Business'),
                                        amount: businessTotal,
                                        hidden: privacyHidden,
                                        color: theme.colorScheme.tertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (active.isNotEmpty) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    context.tr(
                                      'Итого на счетах (${active.length})',
                                      'Total across wallets (${active.length})',
                                    ),
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatMaskedAmount(
                                    totalIncluded,
                                    hidden: privacyHidden,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      SegmentedButton<_AccountPurposeFilter>(
                        segments: [
                          ButtonSegment(
                            value: _AccountPurposeFilter.all,
                            label: Text(context.tr('Все', 'All')),
                          ),
                          ButtonSegment(
                            value: _AccountPurposeFilter.personal,
                            label: Text(context.tr('Личные', 'Personal')),
                            icon: const Icon(Icons.person_outline_rounded, size: 16),
                          ),
                          ButtonSegment(
                            value: _AccountPurposeFilter.business,
                            label: Text(context.tr('Бизнес', 'Business')),
                            icon: const Icon(Icons.business_center_outlined, size: 16),
                          ),
                        ],
                        selected: {_selectedFilter},
                        onSelectionChanged: (selection) =>
                            setState(() => _selectedFilter = selection.first),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => showAccountEditorSheet(
                                context,
                                initialPurpose:
                                    _selectedFilter == _AccountPurposeFilter.business
                                        ? AccountPurpose.business
                                        : AccountPurpose.personal,
                              ),
                              icon: const Icon(Icons.add_card_rounded, size: 17),
                              label: Text(
                                context.tr('Новый кошелёк', 'New Wallet'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () => showNewTransactionSheet(
                                context,
                                initialKind: TransactionKind.transfer,
                              ),
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 17,
                              ),
                              label: Text(context.l10n.transfer),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (active.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 26,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    context.tr(
                                      'Добавленных кошельков и банков пока нет — нажмите «Новый кошелёк», чтобы добавить свои.',
                                      'No custom wallets added yet — tap New Wallet to add yours.',
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (useTwoColumns)
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: active.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: 142,
                          ),
                          itemBuilder: (context, index) => _WalletCard(
                            account: active[index],
                            purpose: accountPurposes[active[index].id] ?? AccountPurpose.personal,
                            baseCurrency: baseCurrency,
                            privacyHidden: privacyHidden,
                            skin: CardSkinCatalog.byId(
                              accountSkins[active[index].id],
                            ),
                            customSkinPath: CardSkinCatalog.customFilePath(
                              accountSkins[active[index].id],
                            ),
                            convertedText: active[index].currency.code ==
                                    baseCurrency.code
                                ? null
                                : formatMaskedAmount(
                                    rateTable.convert(
                                      active[index].balance,
                                      baseCurrency,
                                    ),
                                    hidden: privacyHidden,
                                  ),
                          ),
                        )
                      else
                        for (final acc in active)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _WalletCard(
                              account: acc,
                              purpose: accountPurposes[acc.id] ?? AccountPurpose.personal,
                              baseCurrency: baseCurrency,
                              privacyHidden: privacyHidden,
                              skin: CardSkinCatalog.byId(accountSkins[acc.id]),
                              customSkinPath: CardSkinCatalog.customFilePath(
                                accountSkins[acc.id],
                              ),
                              convertedText:
                                  acc.currency.code == baseCurrency.code
                                      ? null
                                      : formatMaskedAmount(
                                          rateTable.convert(
                                            acc.balance,
                                            baseCurrency,
                                          ),
                                          hidden: privacyHidden,
                                        ),
                            ),
                          ),
                      if (archived.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ExpansionTile(
                          title: Text(
                            context.tr(
                              'Архивные кошельки (${archived.length})',
                              'Archived wallets (${archived.length})',
                            ),
                            style: theme.textTheme.titleSmall,
                          ),
                          children: [
                            for (final acc in archived)
                              ListTile(
                                title: Text(acc.name),
                                leading: Icon(
                                  (accountPurposes[acc.id] ?? AccountPurpose.personal) == AccountPurpose.business
                                      ? Icons.business_center_outlined
                                      : Icons.person_outline_rounded,
                                ),
                                subtitle: Text(
                                  formatMaskedAmount(
                                    acc.balance,
                                    hidden: privacyHidden,
                                  ),
                                ),
                                trailing: TextButton(
                                  onPressed: () => ref
                                      .read(ledgerRepositoryProvider)
                                      .setAccountArchived(
                                        acc.id,
                                        archived: false,
                                      ),
                                  child: Text(
                                    context.tr('Восстановить', 'Restore'),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.account,
    required this.purpose,
    required this.baseCurrency,
    required this.privacyHidden,
    required this.convertedText,
    this.skin,
    this.customSkinPath,
  });

  final Account account;
  final AccountPurpose purpose;
  final Currency baseCurrency;
  final bool privacyHidden;
  final String? convertedText;
  final CardSkin? skin;
  final String? customSkinPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasArtwork = skin != null || customSkinPath != null;
    return TactileGradientCard(
      height: hasArtwork ? 152 : null,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      onTap: () => showAccountDetailSheet(context, account: account),
      skin: skin,
      customSkinPath: customSkinPath,
      showFxBadge: hasArtwork,
      colors: [
        Color(account.colorArgb),
        Color.lerp(Color(account.colorArgb), Colors.black, 0.28)!,
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.byKey(account.iconKey),
                color: Colors.white,
                size: 17,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '${account.currency.code} ${account.currency.symbol}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatMaskedAmount(account.balance, hidden: privacyHidden),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  Text(
                    '${purpose.label(context.isEn)} • ${account.type.label(context.isEn)}' +
                        (account.includeInTotal
                            ? ''
                            : context.tr(' • Скрыт', ' • Hidden')),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              if (convertedText != null)
                Text(
                  '≈ $convertedText',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PurposeBalance extends StatelessWidget {
  const _PurposeBalance({
    required this.label,
    required this.amount,
    required this.hidden,
    required this.color,
  });

  final String label;
  final Money amount;
  final bool hidden;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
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
          const SizedBox(height: 3),
          Text(
            formatMaskedAmount(amount, hidden: hidden),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
