import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

Future<void> showCurrencySwitcherSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const CurrencySwitcherSheet(),
  );
}

class CurrencySwitcherSheet extends ConsumerWidget {
  const CurrencySwitcherSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final rateTable = ref.watch(exchangeRateTableProvider);
    final repo = ref.read(ledgerRepositoryProvider);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(
              context.tr(
                'Валюта аналитики и курсы',
                'Analytics Currency & Rates',
              ),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Выберите валюту отображения общего капитала и графиков. Все счета сохраняют свою исходную валюту.',
                'Choose the display currency for total net worth and charts. Each account keeps its original currency.',
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            ...CurrencyCatalog.supported.map((currency) {
              final isSelected = currency.code == activeCurrency.code;
              final crossHint = isSelected
                  ? context.tr('Текущая базовая валюта', 'Active base currency')
                  : rateTable.describeRate(currency, activeCurrency);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await repo.setBaseCurrency(currency);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              currency.symbol,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${currency.localizedName(Localizations.localeOf(context).languageCode)} (${currency.code})',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  crossHint,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: theme.colorScheme.primary,
                            )
                          else
                            IconButton(
                              tooltip: context.tr('Изменить курс', 'Edit rate'),
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _showEditRateDialog(
                                context,
                                ref,
                                from: currency,
                                to: activeCurrency,
                                rateTable: rateTable,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _showEditRateDialog(
    BuildContext context,
    WidgetRef ref, {
    required Currency from,
    required Currency to,
    required ExchangeRateTable rateTable,
  }) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          dialogContext.tr(
            'Курс ${from.code} → ${to.code}',
            'Rate ${from.code} → ${to.code}',
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: dialogContext.tr(
              'Сколько ${to.code} за 1 ${from.code}',
              'How many ${to.code} per 1 ${from.code}',
            ),
            hintText: dialogContext.tr('Например, 92.50', 'e.g. 92.50'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final parsed = ExchangeRate.tryParse(
                baseCode: from.code,
                quoteCode: to.code,
                decimalRate: controller.text,
                updatedAt: DateTime.now().toUtc(),
              );
              if (parsed != null) {
                await ref
                    .read(ledgerRepositoryProvider)
                    .upsertExchangeRate(parsed);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              }
            },
            child: Text(dialogContext.tr('Сохранить', 'Save')),
          ),
        ],
      ),
    );
  }
}
