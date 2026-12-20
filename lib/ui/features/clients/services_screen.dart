import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/domain/models/service_offering.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(serviceCatalogProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Мои услуги', 'My Services')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showServiceEditor(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('Добавить услугу', 'Add service')),
      ),
      body: services.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            context.tr(
              'Не удалось загрузить каталог услуг',
              'Could not load service catalog',
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.work_outline_rounded,
                      size: 44,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'Пока нет сохранённых услуг',
                        'No saved services yet',
                      ),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(
                        'Добавьте услуги с обычной стоимостью и длительностью. Потом их можно будет быстро выбирать при записи клиента.',
                        'Add services with their usual price and duration. You can then select them quickly when booking a client.',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final service = items[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.design_services_outlined,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    service.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${service.price.format()} • ${service.durationMinutes} ${context.tr('мин', 'min')}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _showServiceEditor(
                          context,
                          ref,
                          existing: service,
                        );
                      } else if (value == 'delete') {
                        await _confirmDelete(context, ref, service);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.tr('Изменить', 'Edit')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.tr('Удалить', 'Delete')),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ServiceOffering service,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          dialogCtx.tr('Удалить услугу?', 'Delete service?'),
        ),
        content: Text(
          dialogCtx.tr(
            '«${service.name}» будет удалена из каталога. Уже созданные записи клиентов останутся без изменений.',
            '“${service.name}” will be removed from the catalog. Existing client bookings will not change.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(dialogCtx.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(dialogCtx.tr('Удалить', 'Delete')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(ledgerRepositoryProvider).deleteServiceOffering(service.id);
    }
  }

  Future<void> _showServiceEditor(
    BuildContext context,
    WidgetRef ref, {
    ServiceOffering? existing,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ServiceEditorDialog(existing: existing),
    );
  }
}

class _ServiceEditorDialog extends ConsumerStatefulWidget {
  const _ServiceEditorDialog({this.existing});

  final ServiceOffering? existing;

  @override
  ConsumerState<_ServiceEditorDialog> createState() =>
      _ServiceEditorDialogState();
}

class _ServiceEditorDialogState extends ConsumerState<_ServiceEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late Currency _currency;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final service = widget.existing;
    _nameController = TextEditingController(text: service?.name ?? '');
    _priceController = TextEditingController(
      text: service == null ? '' : service.price.toPlainInputString(),
    );
    _durationController = TextEditingController(
      text: (service?.durationMinutes ?? 60).toString(),
    );
    _currency = service?.currency ??
        (ref.read(baseCurrencyProvider).value ?? CurrencyCatalog.rub);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? context.tr('Новая услуга', 'New service')
            : context.tr('Изменить услугу', 'Edit service'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('Название услуги', 'Service name'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: context.tr('Обычная стоимость', 'Default price'),
                suffixText: _currency.symbol,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<Currency>(
              initialValue: _currency,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.tr('Валюта', 'Currency'),
              ),
              items: CurrencyCatalog.supported
                  .map(
                    (currency) => DropdownMenuItem(
                      value: currency,
                      child: Text(
                        '${currency.code} • ${currency.symbol}',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _currency = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.tr('Длительность (минуты)', 'Duration (minutes)'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(context.tr('Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(context.tr('Сохранить', 'Save')),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final price = Money.tryParse(_priceController.text, _currency);
    final duration = int.tryParse(_durationController.text.trim());

    if (name.isEmpty) {
      setState(() => _error = context.tr(
            'Введите название услуги.',
            'Enter a service name.',
          ));
      return;
    }
    if (price == null || price.minorUnits <= 0) {
      setState(() => _error = context.tr(
            'Укажите стоимость больше нуля.',
            'Enter a price greater than zero.',
          ));
      return;
    }
    if (duration == null || duration < 5 || duration > 1440) {
      setState(() => _error = context.tr(
            'Длительность должна быть от 5 до 1440 минут.',
            'Duration must be between 5 and 1440 minutes.',
          ));
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final now = DateTime.now().toUtc();
    final existing = widget.existing;
    final service = ServiceOffering(
      id: existing?.id ?? IdGenerator.newId(),
      name: name,
      priceMinor: price.minorUnits,
      currencyCode: _currency.code,
      durationMinutes: duration,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      await ref.read(ledgerRepositoryProvider).saveServiceOffering(service);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.tr(
            'Не удалось сохранить услугу.',
            'Could not save service.',
          );
        });
      }
    }
  }
}
