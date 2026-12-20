import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';

enum _ClientBookingMode { newClient, existingClient }

enum _RepeatPreset {
  once('Разово', 'Once', 1, 0),
  weekly2('×2 (нед.)', '×2 (wk)', 2, 7),
  weekly4('×4 (нед.)', '×4 (wk)', 4, 7),
  biweekly2('×2 (2 нед.)', '×2 (2 wk)', 2, 14);

  const _RepeatPreset(this.labelRu, this.labelEn, this.count, this.intervalDays);
  final String labelRu;
  final String labelEn;
  final int count;
  final int intervalDays;

  String label(bool isEn) => isEn ? labelEn : labelRu;
}

Future<void> showScheduleAppointmentSheet(
  BuildContext context, {
  Client? preselectedClient,
  DateTime? initialDate,
  TimeOfDay? initialTime,
  String? initialServiceTitle,
  int? initialPriceMinor,
  Currency? initialCurrency,
  bool isRepeat = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ScheduleAppointmentSheet(
      preselectedClient: preselectedClient,
      initialDate: initialDate,
      initialTime: initialTime,
      initialServiceTitle: initialServiceTitle,
      initialPriceMinor: initialPriceMinor,
      initialCurrency: initialCurrency,
      isRepeat: isRepeat,
    ),
  );
}

class _ScheduleAppointmentSheet extends ConsumerStatefulWidget {
  const _ScheduleAppointmentSheet({
    this.preselectedClient,
    this.initialDate,
    this.initialTime,
    this.initialServiceTitle,
    this.initialPriceMinor,
    this.initialCurrency,
    this.isRepeat = false,
  });

  final Client? preselectedClient;
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  final String? initialServiceTitle;
  final int? initialPriceMinor;
  final Currency? initialCurrency;
  final bool isRepeat;

  @override
  ConsumerState<_ScheduleAppointmentSheet> createState() =>
      _ScheduleAppointmentSheetState();
}

class _ScheduleAppointmentSheetState
    extends ConsumerState<_ScheduleAppointmentSheet> {
  late final TextEditingController _serviceCtrl;
  late final TextEditingController _priceCtrl;
  final _newClientNameCtrl = TextEditingController();
  final _newClientPhoneCtrl = TextEditingController();

  late _ClientBookingMode _mode;
  String? _selectedClientId;
  late DateTime _date;
  late TimeOfDay _time;
  late Currency _currency;
  _RepeatPreset _repeatPreset = _RepeatPreset.once;
  String? _selectedServiceId;
  int _durationMinutes = 60;
  bool _paidImmediately = false;
  String? _selectedAccountId;
  bool _accountManuallySelected = false;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _currency = widget.initialCurrency ??
        (ref.read(baseCurrencyProvider).value ?? CurrencyCatalog.rub);
    _serviceCtrl = TextEditingController(text: widget.initialServiceTitle ?? '');
    _priceCtrl = TextEditingController(
      text: widget.initialPriceMinor != null && widget.initialPriceMinor! > 0
          ? Money(
              minorUnits: widget.initialPriceMinor!,
              currency: _currency,
            ).toPlainInputString()
          : '',
    );

    if (widget.preselectedClient != null) {
      _mode = _ClientBookingMode.existingClient;
      _selectedClientId = widget.preselectedClient!.id;
    } else {
      _mode = _ClientBookingMode.newClient;
      _selectedClientId = null;
    }

    final base = widget.initialDate ?? DateTime.now();
    _date = DateTime(base.year, base.month, base.day);
    _time = widget.initialTime ?? const TimeOfDay(hour: 14, minute: 0);
  }

  @override
  void dispose() {
    _serviceCtrl.dispose();
    _priceCtrl.dispose();
    _newClientNameCtrl.dispose();
    _newClientPhoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final services = (ref.watch(servicesProvider).value ?? const <ServiceOffering>[])
        .where((service) => service.isActive)
        .toList();
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final accountPurposes =
        ref.watch(accountPurposesProvider).value ?? const <String, AccountPurpose>{};
    final theme = Theme.of(context);

    if (!_accountManuallySelected && accounts.isNotEmpty) {
      final businessAccount = accounts.where(
        (account) =>
            (accountPurposes[account.id] ?? AccountPurpose.personal) ==
            AccountPurpose.business,
      ).firstOrNull;
      _selectedAccountId = (businessAccount ?? accounts.first).id;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        2,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isRepeat
                  ? context.tr('Повторная запись', 'Repeat Booking')
                  : context.tr('Запись клиента', 'Book Client'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (clients.isNotEmpty) ...[
              SegmentedButton<_ClientBookingMode>(
                segments: [
                  ButtonSegment(
                    value: _ClientBookingMode.newClient,
                    label: Text(context.tr('Новый клиент', 'New Client')),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: _ClientBookingMode.existingClient,
                    label: Text(context.tr('Из базы', 'Existing')),
                    icon: const Icon(Icons.people_outline_rounded, size: 16),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _mode = s.first;
                    if (_mode == _ClientBookingMode.existingClient &&
                        _selectedClientId == null) {
                      _selectedClientId = clients.first.id;
                    }
                    _errorText = null;
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
            if (_mode == _ClientBookingMode.newClient || clients.isEmpty) ...[
              TextField(
                controller: _newClientNameCtrl,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText:
                      context.tr('Имя нового клиента', 'New client name'),
                  prefixIcon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _newClientPhoneCtrl,
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Телефон / контакт (необязательно)',
                    'Phone / contact (optional)',
                  ),
                  prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                ),
              ),
            ] else ...[
              DropdownButtonFormField<String>(
                initialValue:
                    clients.any((c) => c.id == _selectedClientId)
                        ? _selectedClientId
                        : clients.first.id,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Выберите клиента из базы',
                    'Select existing client',
                  ),
                ),
                items: clients
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedClientId = v),
              ),
            ],
            const SizedBox(height: 10),
            if (services.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                initialValue: services.any((service) => service.id == _selectedServiceId)
                    ? _selectedServiceId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('Услуга из прайса', 'Service from price list'),
                  prefixIcon: const Icon(Icons.design_services_outlined, size: 18),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(context.tr('Ввести вручную', 'Enter manually')),
                  ),
                  ...services.map(
                    (service) => DropdownMenuItem<String?>(
                      value: service.id,
                      child: Text(
                        '${service.name} · ${service.durationMinutes} мин',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (id) {
                  if (id == null) {
                    setState(() => _selectedServiceId = null);
                    return;
                  }
                  final service = services.firstWhere((item) => item.id == id);
                  setState(() {
                    _selectedServiceId = service.id;
                    _serviceCtrl.text = service.name;
                    _priceCtrl.text = Money(
                      minorUnits: service.priceMinor,
                      currency: service.currency,
                    ).toPlainInputString();
                    _currency = service.currency;
                    _durationMinutes = service.durationMinutes;
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _serviceCtrl,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() => _selectedServiceId = null),
              decoration: InputDecoration(
                labelText: context.tr('Услуга / работа', 'Service / work'),
                prefixIcon: const Icon(Icons.work_outline_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                context.tr(
                  'Длительность: $_durationMinutes мин.',
                  'Duration: $_durationMinutes min.',
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                    decoration: InputDecoration(
                      labelText: context.tr('Сумма', 'Amount'),
                      suffixText: _currency.symbol,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 118,
                  child: DropdownButtonFormField<Currency>(
                    isExpanded: true,
                    initialValue: _currency,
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
                      if (v != null) setState(() => _currency = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppleDateTimeSelector(
              date: _date,
              time: _time,
              onDateChanged: (d) => setState(() => _date = d),
              onTimeChanged: (t) => setState(() => _time = t),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr(
                'Повторное добавление в календарь',
                'Repeat in calendar',
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _RepeatPreset.values.map((preset) {
                return ChoiceChip(
                  selected: _repeatPreset == preset,
                  label: Text(preset.label(context.isEn)),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _repeatPreset = preset);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr(
                  'Клиент уже оплатил (первый визит)',
                  'Client already paid (first visit)',
                ),
              ),
              subtitle: Text(
                context.tr(
                  'Зачислит оплату на выбранный кошелёк',
                  'Credits payment to selected wallet',
                ),
              ),
              value: _paidImmediately,
              onChanged: (v) => setState(() => _paidImmediately = v),
            ),
            if (_paidImmediately && accounts.isEmpty) ...[
              const SizedBox(height: 4),
              OutlinedButton.icon(
                onPressed: () => showAccountEditorSheet(
                    context,
                    initialPurpose: AccountPurpose.business,
                  ),
                icon: const Icon(Icons.add_card_rounded, size: 17),
                label: Text(
                  context.tr(
                    'Добавить кошелёк для оплаты',
                    'Add wallet for payment',
                  ),
                ),
              ),
            ] else if (_paidImmediately && accounts.isNotEmpty) ...[
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _selectedAccountId,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'На какой кошелёк зачислить',
                    'Credit to wallet',
                  ),
                ),
                items: accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.name} (${a.currency.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedAccountId = v;
                  _accountManuallySelected = true;
                }),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _saving ? null : () => _submit(clients, accounts),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(
                _repeatPreset.count > 1
                    ? context.tr(
                        'Создать ${_repeatPreset.count} записей',
                        'Create ${_repeatPreset.count} bookings',
                      )
                    : (_paidImmediately
                        ? context.tr(
                            'Записать и зачислить',
                            'Book & Credit Payment',
                          )
                        : context.tr('Поставить в календарь', 'Add to Calendar')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(List<Client> clients, List<Account> accounts) async {
    if (_paidImmediately &&
        (_selectedAccountId == null ||
            !accounts.any((a) => a.id == _selectedAccountId))) {
      setState(
        () => _errorText = context.tr(
          'Сначала добавьте кошелёк для зачисления оплаты.',
          'Add a wallet first to credit payment.',
        ),
      );
      return;
    }

    final repo = ref.read(ledgerRepositoryProvider);
    final parsedPrice =
        Money.tryParse(_priceCtrl.text, _currency) ?? Money.zero(_currency);
    if (_paidImmediately && parsedPrice.minorUnits <= 0) {
      setState(
        () => _errorText = context.tr(
          'Укажите сумму оплаты больше нуля.',
          'Specify payment amount greater than zero.',
        ),
      );
      return;
    }

    final defaultService = context.tr('Визит / Услуга', 'Visit / Service');
    final missingNameErr = context.tr(
      'Введите имя нового клиента.',
      'Enter new client name.',
    );
    String? clientId;

    if (_mode == _ClientBookingMode.newClient || clients.isEmpty) {
      final newName = _newClientNameCtrl.text.trim();
      if (newName.isEmpty) {
        setState(() => _errorText = missingNameErr);
        return;
      }
      const palette = AppIcons.paletteColors;
      final nextColor = palette[clients.length % palette.length];
      final created = await repo.upsertClient(
        name: newName,
        phone: _newClientPhoneCtrl.text,
        colorArgb: nextColor,
      );
      clientId = created.id;
    } else {
      clientId = _selectedClientId ?? clients.first.id;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final service = _serviceCtrl.text.trim().isEmpty
        ? defaultService
        : _serviceCtrl.text.trim();

    for (var i = 0; i < _repeatPreset.count; i++) {
      final visitDate = DateTime(
        _date.year,
        _date.month,
        _date.day + (i * _repeatPreset.intervalDays),
        _time.hour,
        _time.minute,
      );

      final appt = await repo.scheduleAppointment(
        clientId: clientId,
        serviceTitle: service,
        scheduledAt: visitDate,
        priceMinor: parsedPrice.minorUnits,
        currency: _currency,
        durationMinutes: _durationMinutes,
      );

      if (i == 0 && _paidImmediately && _selectedAccountId != null) {
        final targetAcc =
            accounts.firstWhere((a) => a.id == _selectedAccountId);
        final rateTable = ref.read(exchangeRateTableProvider);
        final convertedToAcc =
            rateTable.convert(parsedPrice, targetAcc.currency);
        await repo.completeAppointmentWithPayment(
          appointmentId: appt.id,
          accountId: targetAcc.id,
          finalAmountMinor: convertedToAcc.minorUnits,
        );
      }
    }

    unawaited(HapticFeedback.lightImpact());
    if (mounted) Navigator.of(context).pop();
  }
}
