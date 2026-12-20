import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/pixel_fx.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';

Future<void> showCompleteAppointmentPaymentDialog(
  BuildContext context, {
  required ClientAppointment appointment,
  required String clientName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CompletePaymentSheet(
      appointment: appointment,
      clientName: clientName,
    ),
  );
}

class _CompletePaymentSheet extends ConsumerStatefulWidget {
  const _CompletePaymentSheet({
    required this.appointment,
    required this.clientName,
  });

  final ClientAppointment appointment;
  final String clientName;

  @override
  ConsumerState<_CompletePaymentSheet> createState() =>
      _CompletePaymentSheetState();
}

class _CompletePaymentSheetState extends ConsumerState<_CompletePaymentSheet> {
  late final TextEditingController _amountCtrl;
  String? _selectedAccountId;
  bool _accountManuallySelected = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: widget.appointment.priceMinor > 0
          ? widget.appointment.price.toPlainInputString()
          : '',
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final purposes =
        ref.watch(accountPurposesProvider).value ??
            const <String, AccountPurpose>{};
    final theme = Theme.of(context);

    if (!_accountManuallySelected && accounts.isNotEmpty) {
      final businessAccounts = accounts
          .where(
            (account) =>
                (purposes[account.id] ?? AccountPurpose.personal) ==
                AccountPurpose.business,
          )
          .toList();
      final matchingBusinessCurrency = businessAccounts
          .where((a) => a.currency.code == widget.appointment.currency.code)
          .firstOrNull;
      final matchingCurrency = accounts
          .where((a) => a.currency.code == widget.appointment.currency.code)
          .firstOrNull;
      _selectedAccountId =
          (matchingBusinessCurrency ?? businessAccounts.firstOrNull ??
                  matchingCurrency ??
                  accounts.first)
              .id;
    }

    final selectedAcc =
        accounts.where((a) => a.id == _selectedAccountId).firstOrNull;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        2,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.tr('Оплата', 'Payment')}: ${widget.clientName}',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            widget.appointment.serviceTitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              labelText: context.tr('Полученная сумма', 'Amount received'),
              suffixText: selectedAcc?.currency.symbol ?? '₽',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('Зачислить на кошелёк', 'Credit to wallet'),
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: 6),
          if (accounts.isEmpty)
            OutlinedButton.icon(
              onPressed: () => showAccountEditorSheet(
                context,
                initialPurpose: AccountPurpose.business,
              ),
              icon: const Icon(Icons.add_card_rounded, size: 17),
              label: Text(
                context.tr('Сначала добавьте кошелёк', 'Add a wallet first'),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: accounts.map((acc) {
                final selected = acc.id == _selectedAccountId;
                return ChoiceChip(
                  selected: selected,
                  label: Text('${acc.name} • ${acc.balance.format()}'),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedAccountId = acc.id;
                      _accountManuallySelected = true;
                    });
                  },
                );
              }).toList(),
            ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () async {
              if (selectedAcc == null) {
                setState(
                  () => _errorText = context.tr(
                    'Сначала добавьте кошелёк для зачисления.',
                    'Add a wallet first to credit payment.',
                  ),
                );
                return;
              }
              final parsed =
                  Money.tryParse(_amountCtrl.text, selectedAcc.currency);
              if (parsed == null || parsed.minorUnits <= 0) {
                setState(
                  () => _errorText = context.tr(
                    'Введите сумму оплаты больше нуля.',
                    'Enter payment amount greater than zero.',
                  ),
                );
                return;
              }
              unawaited(HapticFeedback.mediumImpact());
              await ref
                  .read(ledgerRepositoryProvider)
                  .completeAppointmentWithPayment(
                    appointmentId: widget.appointment.id,
                    accountId: selectedAcc.id,
                    finalAmountMinor: parsed.minorUnits,
                  );
              if (context.mounted) {
                showPixelConfetti(context);
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.payments_rounded, size: 18),
            label: Text(
              context.tr('Зачислить на кошелёк', 'Credit to Wallet'),
            ),
          ),
        ],
      ),
    );
  }
}
