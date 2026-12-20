import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/settings/settings_screen.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final budgetScopes =
        ref.watch(budgetScopesProvider).value ?? const <String, BudgetScope>{};
    final themeMode = ref.watch(themeModeProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Бюджеты и настройки', 'Budgets & Settings'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          SettingsActionButton(onTap: () => context.push('/settings')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: summaryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Text('${context.tr('Ошибка', 'Error')}: $e'),
            ),
            data: (summary) => ListView(
              physics: AppTheme.scrollPhysics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Каждый лимит можно привязать ко всем счетам, только к личным или только к бизнес-счетам — аналитика учтёт выбранную область автоматически.',
                              'Each budget can track all accounts, personal accounts only, or business accounts only — analytics calculates each scope automatically.',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () => _showSetBudgetSheet(context, ref),
                  icon: const Icon(Icons.add_chart_rounded),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      context.tr(
                        'Задать месячный лимит расходов',
                        'Set Monthly Expense Limit',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (summary.budgetStatuses.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Text(
                        context.tr(
                          'Лимиты пока не заданы. Установите общий месячный бюджет или лимит на отдельные категории (например, Кафе или Покупки), чтобы отслеживать темп трат.',
                          'No budgets set yet. Add an overall monthly cap or category limits (e.g., Dining or Shopping) to track spending pace.',
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  for (final status in summary.budgetStatuses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    status.category == null
                                        ? Icons.shield_outlined
                                        : AppIcons.byKey(
                                            status.category!.iconKey,
                                          ),
                                    color: status.isExceeded
                                        ? AppTheme.expenseColor(context)
                                        : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          status.category == null
                                              ? context.tr(
                                                  'Общий месячный бюджет',
                                                  'Overall Monthly Budget',
                                                )
                                              : localizedCategoryName(
                                                  context,
                                                  status.category!,
                                                ),
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _scopeLabel(
                                            context,
                                            budgetScopes[status.budget.id] ??
                                                BudgetScope.all,
                                          ),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<BudgetScope>(
                                    tooltip: context.tr(
                                      'Изменить область',
                                      'Change scope',
                                    ),
                                    icon: const Icon(
                                      Icons.filter_list_rounded,
                                      size: 18,
                                    ),
                                    onSelected: (scope) => ref
                                        .read(ledgerRepositoryProvider)
                                        .setBudgetScope(
                                          status.budget.id,
                                          scope,
                                        ),
                                    itemBuilder: (menuCtx) => [
                                      for (final s in BudgetScope.values)
                                        PopupMenuItem<BudgetScope>(
                                          value: s,
                                          child: Text(_scopeLabel(menuCtx, s)),
                                        ),
                                    ],
                                  ),
                                  IconButton(
                                    tooltip: context.tr(
                                      'Удалить лимит',
                                      'Delete limit',
                                    ),
                                    onPressed: () => ref
                                        .read(ledgerRepositoryProvider)
                                        .deleteBudget(status.budget.id),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${context.tr('Потрачено', 'Spent')}: ${formatMaskedAmount(status.spentInBase, hidden: privacyHidden)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                  Text(
                                    '${context.tr('Лимит', 'Limit')}: ${formatMaskedAmount(status.limitInBase, hidden: privacyHidden)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: status.utilization.clamp(0.0, 1.0),
                                  minHeight: 9,
                                  color: status.isExceeded
                                      ? AppTheme.expenseColor(context)
                                      : (status.utilization > 0.8
                                          ? Colors.amber.shade700
                                          : AppTheme.incomeColor(context)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                status.isExceeded
                                    ? '${context.tr('Перерасход', 'Exceeded')}: ${formatMaskedAmount(status.remainingInBase.abs(), hidden: privacyHidden)}'
                                    : '${context.tr('Остаток до конца месяца', 'Remaining this month')}: ${formatMaskedAmount(status.remainingInBase, hidden: privacyHidden)}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: status.isExceeded
                                      ? AppTheme.expenseColor(context)
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 24),
                Text(
                  context.tr('Оформление приложения', 'App Appearance'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                AppleSlidingToggle<ThemeMode>(
                  selected: themeMode,
                  segments: [
                    (
                      value: ThemeMode.system,
                      label: context.tr('Система', 'System'),
                      icon: Icons.brightness_auto_rounded,
                    ),
                    (
                      value: ThemeMode.light,
                      label: context.tr('Светлая', 'Light'),
                      icon: Icons.light_mode_rounded,
                    ),
                    (
                      value: ThemeMode.dark,
                      label: context.tr('Тёмная', 'Dark'),
                      icon: Icons.dark_mode_rounded,
                    ),
                  ],
                  onChanged: (mode) =>
                      ref.read(themeModeProvider.notifier).setMode(mode),
                ),
                const SizedBox(height: 24),
                InsetGroupedSection(
                  header: context.tr(
                    'Данные и синхронизация',
                    'Data & Sync',
                  ),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.translate_rounded),
                      title: Text(context.l10n.languageTitle),
                      subtitle: Text(
                        context.isEn ? 'English' : 'Русский',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.data_object_rounded),
                      title: Text(
                        context.tr(
                          'Экспорт слепка базы (JSON)',
                          'Export database snapshot (JSON)',
                        ),
                      ),
                      subtitle: Text(
                        context.tr(
                          'Записей в очереди синхронизации Supabase Outbox: ${summary.pendingSyncCount}',
                          'Pending Supabase Outbox events: ${summary.pendingSyncCount}',
                        ),
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () async {
                          final msg = context.tr(
                            'JSON-слепок базы скопирован в буфер обмена',
                            'JSON snapshot copied to clipboard',
                          );
                          final jsonStr = await ref
                              .read(ledgerRepositoryProvider)
                              .exportLedgerJson();
                          await Clipboard.setData(
                            ClipboardData(text: jsonStr),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg)),
                            );
                          }
                        },
                        child: Text(context.tr('Скопировать', 'Copy')),
                      ),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_rounded,
                        color: theme.colorScheme.error,
                      ),
                      title: Text(
                        context.l10n.resetDataTitle,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      trailing: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.errorContainer,
                          foregroundColor: theme.colorScheme.onErrorContainer,
                        ),
                        onPressed: () => showResetAllDataDialog(context, ref),
                        child: Text(context.l10n.resetDataButton),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSetBudgetSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final amountCtrl = TextEditingController();
    final categories =
        (ref.read(categoriesProvider).value ?? const <Category>[])
            .where((c) => c.kind == CategoryKind.expense)
            .toList();
    var selectedCurrency =
        ref.read(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    var selectedScope = BudgetScope.all;
    String? selectedCategoryId;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('Месячный лимит бюджета', 'Monthly Budget Limit'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<BudgetScope>(
                segments: [
                  ButtonSegment<BudgetScope>(
                    value: BudgetScope.all,
                    label: Text(context.tr('Все', 'All')),
                  ),
                  ButtonSegment<BudgetScope>(
                    value: BudgetScope.personal,
                    label: Text(context.tr('Личное', 'Personal')),
                  ),
                  ButtonSegment<BudgetScope>(
                    value: BudgetScope.business,
                    label: Text(context.tr('Бизнес', 'Business')),
                  ),
                ],
                selected: {selectedScope},
                onSelectionChanged: (selection) =>
                    setModalState(() => selectedScope = selection.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: selectedCategoryId,
                decoration: InputDecoration(
                  labelText: context.tr('Область бюджета', 'Budget Scope'),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    child: Text(
                      context.tr(
                        'Общий лимит на все расходы',
                        'Overall limit for all expenses',
                      ),
                    ),
                  ),
                  ...categories.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text(localizedCategoryName(context, c)),
                    ),
                  ),
                ],
                onChanged: (v) => setModalState(() => selectedCategoryId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.tr('Сумма лимита', 'Limit amount'),
                        suffixText: selectedCurrency.symbol,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 118,
                    child: DropdownButtonFormField<Currency>(
                      isExpanded: true,
                      initialValue: selectedCurrency,
                      decoration: InputDecoration(
                        labelText: context.tr('Валюта', 'Currency'),
                      ),
                      items: CurrencyCatalog.supported
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                '${c.code} ${c.symbol}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => selectedCurrency = v);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final parsed =
                      Money.tryParse(amountCtrl.text, selectedCurrency);
                  if (parsed == null || parsed.minorUnits <= 0) return;
                  final saved =
                      await ref.read(ledgerRepositoryProvider).upsertBudget(
                            limitAmountMinor: parsed.minorUnits,
                            currency: selectedCurrency,
                            categoryId: selectedCategoryId,
                          );
                  await ref
                      .read(ledgerRepositoryProvider)
                      .setBudgetScope(saved.id, selectedScope);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(context.tr('Сохранить лимит', 'Save limit')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _scopeLabel(BuildContext context, BudgetScope scope) {
    return switch (scope) {
      BudgetScope.all => context.tr('Все счета', 'All accounts'),
      BudgetScope.personal => context.tr('Только личные', 'Personal only'),
      BudgetScope.business => context.tr('Только бизнес', 'Business only'),
    };
  }
}
