import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';

Future<void> showNewTransactionSheet(
  BuildContext context, {
  TransactionKind initialKind = TransactionKind.expense,
  String? initialAccountId,
  FinancialTransaction? existingTransaction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => NewTransactionSheet(
      initialKind: initialKind,
      initialAccountId: initialAccountId,
      existingTransaction: existingTransaction,
    ),
  );
}

class NewTransactionSheet extends ConsumerStatefulWidget {
  const NewTransactionSheet({
    this.initialKind = TransactionKind.expense,
    this.initialAccountId,
    this.existingTransaction,
    super.key,
  });

  final TransactionKind initialKind;
  final String? initialAccountId;
  final FinancialTransaction? existingTransaction;

  @override
  ConsumerState<NewTransactionSheet> createState() =>
      _NewTransactionSheetState();
}

class _NewTransactionSheetState extends ConsumerState<NewTransactionSheet> {
  late TransactionKind _kind;
  late final TextEditingController _amountController;
  late final TextEditingController _destAmountController;
  late final TextEditingController _noteController;

  String? _selectedAccountId;
  String? _destinationAccountId;
  String? _selectedCategoryId;
  String? _selectedClientId;
  late DateTime _occurredAt;
  bool _destManuallyEdited = false;
  String? _errorText;
  bool _saving = false;

  bool get _isEdit => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTransaction;
    _kind = tx?.kind ?? widget.initialKind;
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toPlainInputString() : '',
    );
    _destAmountController = TextEditingController(
      text: tx?.destinationAmount != null
          ? tx!.destinationAmount!.toPlainInputString()
          : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
    _selectedAccountId = tx?.accountId ?? widget.initialAccountId;
    _destinationAccountId = tx?.destinationAccountId;
    _selectedCategoryId = tx?.categoryId;
    _selectedClientId = tx?.clientId;
    _occurredAt = tx?.occurredAt ?? DateTime.now();
    _destManuallyEdited = tx?.destinationAmount != null;
    _amountController.addListener(_recomputeConvertedTransfer);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _destAmountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _recomputeConvertedTransfer() {
    if (_kind != TransactionKind.transfer || _destManuallyEdited) return;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final src = accounts.where((a) => a.id == _selectedAccountId).firstOrNull;
    final dst =
        accounts.where((a) => a.id == _destinationAccountId).firstOrNull;
    if (src == null || dst == null) return;

    final parsed = Money.tryParse(_amountController.text, src.currency);
    if (parsed == null || parsed.minorUnits <= 0) {
      _destAmountController.text = '';
      return;
    }

    final rateTable = ref.read(exchangeRateTableProvider);
    final converted = rateTable.convert(parsed, dst.currency);
    _destAmountController.text = converted.toPlainInputString();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final allCategories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final theme = Theme.of(context);

    if (accounts.isNotEmpty &&
        (_selectedAccountId == null ||
            !accounts.any((a) => a.id == _selectedAccountId))) {
      _selectedAccountId = accounts.first.id;
    }
    if (accounts.length > 1 &&
        (_destinationAccountId == null ||
            _destinationAccountId == _selectedAccountId ||
            !accounts.any((a) => a.id == _destinationAccountId))) {
      _destinationAccountId =
          accounts.firstWhere((a) => a.id != _selectedAccountId).id;
    }

    final filteredCategories = allCategories
        .where(
          (c) => _kind == TransactionKind.income
              ? c.kind == CategoryKind.income
              : c.kind == CategoryKind.expense,
        )
        .toList();

    if (_kind != TransactionKind.transfer &&
        filteredCategories.isNotEmpty &&
        (_selectedCategoryId == null ||
            !filteredCategories.any((c) => c.id == _selectedCategoryId))) {
      _selectedCategoryId = filteredCategories.first.id;
    }

    final sourceAccount =
        accounts.where((a) => a.id == _selectedAccountId).firstOrNull;
    final destAccount =
        accounts.where((a) => a.id == _destinationAccountId).firstOrNull;
    final isCrossCurrencyTransfer = _kind == TransactionKind.transfer &&
        sourceAccount != null &&
        destAccount != null &&
        sourceAccount.currency.code != destAccount.currency.code;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isEdit)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.tr('Редактирование операции', 'Edit Entry'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Удалить операцию', 'Delete entry'),
                        color: theme.colorScheme.error,
                        onPressed: () async {
                          await ref
                              .read(ledgerRepositoryProvider)
                              .deleteTransaction(
                                widget.existingTransaction!.id,
                              );
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ),
              AppleSlidingToggle<TransactionKind>(
                segments: [
                  (
                    value: TransactionKind.expense,
                    label: TransactionKind.expense.label(context.isEn),
                    icon: Icons.arrow_upward_rounded,
                  ),
                  (
                    value: TransactionKind.income,
                    label: TransactionKind.income.label(context.isEn),
                    icon: Icons.arrow_downward_rounded,
                  ),
                  (
                    value: TransactionKind.transfer,
                    label: TransactionKind.transfer.label(context.isEn),
                    icon: Icons.swap_horiz_rounded,
                  ),
                ],
                selected: _kind,
                onChanged: (selected) {
                  setState(() {
                    _kind = selected;
                    if (_kind != TransactionKind.income) {
                      _selectedClientId = null;
                    }
                    _destManuallyEdited = false;
                    _errorText = null;
                  });
                  _recomputeConvertedTransfer();
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                textInputAction: TextInputAction.done,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                decoration: InputDecoration(
                  labelText: _kind == TransactionKind.transfer
                      ? context.tr('Сумма списания', 'Outgoing amount')
                      : context.tr('Сумма', 'Amount'),
                  suffixText: sourceAccount?.currency.symbol ?? '₽',
                  hintText: '0.00',
                ),
              ),
              if (sourceAccount != null) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final delta in const [500, 1000, 5000])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text('+$delta'),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              final curr = Money.tryParse(
                                    _amountController.text,
                                    sourceAccount.currency,
                                  ) ??
                                  Money.zero(sourceAccount.currency);
                              final added = Money(
                                minorUnits: curr.minorUnits +
                                    delta * sourceAccount.currency.minorFactor,
                                currency: sourceAccount.currency,
                              );
                              _amountController.text =
                                  added.toPlainInputString();
                            },
                          ),
                        ),
                      ActionChip(
                        label: Text(context.tr('Сброс', 'Clear')),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _amountController.clear();
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                _kind == TransactionKind.transfer
                    ? context.tr('Со счёта', 'From wallet')
                    : context.tr('Кошелёк', 'Wallet'),
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              if (accounts.isEmpty)
                OutlinedButton.icon(
                  onPressed: () => showAccountEditorSheet(context),
                  icon: const Icon(Icons.add_card_rounded, size: 17),
                  label: Text(
                    context.tr(
                      'Добавить кошелёк или счёт',
                      'Add a wallet or bank card',
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: accounts.map((acc) {
                    final selected = acc.id == _selectedAccountId;
                    return ChoiceChip(
                      selected: selected,
                      label: Text('${acc.name} • ${acc.balance.format()}'),
                      onSelected: (_) {
                        setState(() {
                          _selectedAccountId = acc.id;
                          if (_destinationAccountId == acc.id &&
                              accounts.length > 1) {
                            _destinationAccountId =
                                accounts.firstWhere((a) => a.id != acc.id).id;
                          }
                          _destManuallyEdited = false;
                        });
                        _recomputeConvertedTransfer();
                      },
                    );
                  }).toList(),
                ),
              if (_kind == TransactionKind.transfer) ...[
                const SizedBox(height: 14),
                Text(
                  context.tr('На счёт', 'To wallet'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                if (accounts.length < 2)
                  Text(
                    context.tr(
                      'Для перевода добавьте второй счёт во вкладке «Кошельки».',
                      'Add a second wallet in the Wallets tab to transfer.',
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: accounts
                        .where((a) => a.id != _selectedAccountId)
                        .map((acc) {
                      final selected = acc.id == _destinationAccountId;
                      return ChoiceChip(
                        selected: selected,
                        label: Text('${acc.name} • ${acc.currency.code}'),
                        onSelected: (_) {
                          setState(() {
                            _destinationAccountId = acc.id;
                            _destManuallyEdited = false;
                          });
                          _recomputeConvertedTransfer();
                        },
                      );
                    }).toList(),
                  ),
                if (isCrossCurrencyTransfer) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _destAmountController,
                    textInputAction: TextInputAction.done,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => _destManuallyEdited = true,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                    decoration: InputDecoration(
                      labelText: context.tr(
                        'Сумма зачисления (${destAccount.currency.code})',
                        'Incoming amount (${destAccount.currency.code})',
                      ),
                      suffixText: destAccount.currency.symbol,
                      helperText: ref
                          .watch(exchangeRateTableProvider)
                          .describeRate(
                            sourceAccount.currency,
                            destAccount.currency,
                          ),
                    ),
                  ),
                ],
              ] else ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tr('Категория', 'Category'),
                      style: theme.textTheme.labelLarge,
                    ),
                    TextButton.icon(
                      onPressed: () => _showAddCategoryDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(context.tr('Своя', 'Custom')),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filteredCategories.map((cat) {
                    final selected = cat.id == _selectedCategoryId;
                    final catColor = Color(cat.colorArgb);
                    return ChoiceChip(
                      selected: selected,
                      avatar: Icon(
                        AppIcons.byKey(cat.iconKey),
                        size: 16,
                        color: selected
                            ? theme.colorScheme.onSecondaryContainer
                            : catColor,
                      ),
                      label: Text(localizedCategoryName(context, cat)),
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = cat.id),
                    );
                  }).toList(),
                ),
                if (_kind == TransactionKind.income && clients.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    context.tr(
                      'Клиент (быстрый выбор)',
                      'Client (quick pick)',
                    ),
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: _selectedClientId == null,
                            label: Text(context.tr('Без клиента', 'None')),
                            onSelected: (_) =>
                                setState(() => _selectedClientId = null),
                          ),
                        ),
                        for (final c in clients.take(6))
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              selected: _selectedClientId == c.id,
                              avatar: CircleAvatar(
                                radius: 9,
                                backgroundColor:
                                    Color(c.colorArgb).withValues(alpha: 0.2),
                                child: Text(
                                  c.initials,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Color(c.colorArgb),
                                  ),
                                ),
                              ),
                              label: Text(c.name),
                              onSelected: (_) => setState(
                                () => _selectedClientId =
                                    _selectedClientId == c.id ? null : c.id,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (clients.length > 6) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String?>(
                      initialValue:
                          clients.any((c) => c.id == _selectedClientId)
                              ? _selectedClientId
                              : null,
                      decoration: InputDecoration(
                        labelText: context.tr(
                          'Или выберите из всего списка',
                          'Or choose from full list',
                        ),
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          child: Text(
                            context.tr('Без привязки к клиенту', 'No client'),
                          ),
                        ),
                        ...clients.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedClientId = v),
                    ),
                  ],
                ],
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _noteController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Заметка (необязательно)',
                    'Note (optional)',
                  ),
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 10),
              AppleDateTimeSelector(
                date: _occurredAt,
                time: TimeOfDay.fromDateTime(_occurredAt),
                futurePresets: false,
                showQuickTimeSlots: false,
                minuteInterval: 1,
                onDateChanged: (picked) => setState(() {
                  _occurredAt = DateTime(
                    picked.year,
                    picked.month,
                    picked.day,
                    _occurredAt.hour,
                    _occurredAt.minute,
                  );
                }),
                onTimeChanged: (picked) => setState(() {
                  _occurredAt = DateTime(
                    _occurredAt.year,
                    _occurredAt.month,
                    _occurredAt.day,
                    picked.hour,
                    picked.minute,
                  );
                }),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _saving ? null : () => _submit(accounts),
                icon: const Icon(Icons.check_rounded),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _isEdit
                        ? context.tr('Обновить операцию', 'Update Entry')
                        : context.tr('Сохранить операцию', 'Save Entry'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit(List<Account> accounts) async {
    final src = accounts.where((a) => a.id == _selectedAccountId).firstOrNull;
    if (src == null) {
      setState(
        () => _errorText = context.tr(
          'Сначала создайте счёт.',
          'Create a wallet first.',
        ),
      );
      return;
    }

    final parsedAmount = Money.tryParse(_amountController.text, src.currency);
    if (parsedAmount == null || parsedAmount.minorUnits <= 0) {
      setState(
        () => _errorText = context.tr(
          'Введите корректную сумму больше нуля.',
          'Enter a valid amount greater than zero.',
        ),
      );
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final repo = ref.read(ledgerRepositoryProvider);
      if (_kind == TransactionKind.transfer) {
        final dst =
            accounts.where((a) => a.id == _destinationAccountId).firstOrNull;
        if (dst == null || dst.id == src.id) {
          setState(() {
            _saving = false;
            _errorText = context.tr(
              'Выберите второй счёт для перевода.',
              'Select a second wallet for transfer.',
            );
          });
          return;
        }

        int destMinor;
        if (src.currency.code == dst.currency.code) {
          destMinor = parsedAmount.minorUnits;
        } else {
          final parsedDest =
              Money.tryParse(_destAmountController.text, dst.currency);
          if (parsedDest == null || parsedDest.minorUnits <= 0) {
            setState(() {
              _saving = false;
              _errorText = context.tr(
                'Укажите сумму зачисления в ${dst.currency.code}.',
                'Enter incoming amount in ${dst.currency.code}.',
              );
            });
            return;
          }
          destMinor = parsedDest.minorUnits;
        }

        if (_isEdit) {
          await repo.replaceTransaction(
            existingTransactionId: widget.existingTransaction!.id,
            kind: TransactionKind.transfer,
            accountId: src.id,
            amountMinor: parsedAmount.minorUnits,
            destinationAccountId: dst.id,
            destinationAmountMinor: destMinor,
            occurredAt: _occurredAt,
            note: _noteController.text,
          );
        } else {
          await repo.recordTransfer(
            sourceAccountId: src.id,
            destinationAccountId: dst.id,
            sourceAmountMinor: parsedAmount.minorUnits,
            destinationAmountMinor: destMinor,
            occurredAt: _occurredAt,
            note: _noteController.text,
          );
        }
      } else {
        final catId = _selectedCategoryId;
        if (catId == null) {
          setState(() {
            _saving = false;
            _errorText = context.tr('Выберите категорию.', 'Select a category.');
          });
          return;
        }
        final clientIdForTx =
            _kind == TransactionKind.income ? _selectedClientId : null;
        if (_isEdit) {
          await repo.replaceTransaction(
            existingTransactionId: widget.existingTransaction!.id,
            kind: _kind,
            accountId: src.id,
            categoryId: catId,
            clientId: clientIdForTx,
            updateClientId: true,
            amountMinor: parsedAmount.minorUnits,
            occurredAt: _occurredAt,
            note: _noteController.text,
          );
        } else {
          await repo.recordExpenseOrIncome(
            kind: _kind,
            accountId: src.id,
            categoryId: catId,
            amountMinor: parsedAmount.minorUnits,
            occurredAt: _occurredAt,
            clientId: clientIdForTx,
            note: _noteController.text,
          );
        }
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = e.toString();
        });
      }
    }
  }

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final catKind = _kind == TransactionKind.income
        ? CategoryKind.income
        : CategoryKind.expense;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          dialogContext.tr(
            'Новая категория (${catKind.label(false)})',
            'New Category (${catKind.label(true)})',
          ),
        ),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: dialogContext.tr(
              'Название категории',
              'Category name',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final text = nameCtrl.text.trim();
              if (text.isEmpty) return;
              final created =
                  await ref.read(ledgerRepositoryProvider).createCategory(
                        name: text,
                        kind: catKind,
                        iconKey: 'more',
                        colorArgb: AppIcons.paletteColors.first,
                      );
              if (mounted) {
                setState(() => _selectedCategoryId = created.id);
              }
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: Text(dialogContext.tr('Добавить', 'Add')),
          ),
        ],
      ),
    );
  }
}
