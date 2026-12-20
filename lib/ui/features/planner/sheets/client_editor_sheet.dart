import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/use_cases/client_contact_links.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';

Future<Client?> showClientEditorSheet(
  BuildContext context, {
  Client? existing,
}) {
  return showModalBottomSheet<Client>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ClientEditorSheet(existing: existing),
  );
}

class _ClientEditorSheet extends ConsumerStatefulWidget {
  const _ClientEditorSheet({this.existing});
  final Client? existing;

  @override
  ConsumerState<_ClientEditorSheet> createState() => _ClientEditorSheetState();
}

class _ClientEditorSheetState extends ConsumerState<_ClientEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _noteCtrl;
  late int _colorArgb;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _phoneCtrl = TextEditingController(text: c?.phone ?? '');
    _noteCtrl = TextEditingController(text: c?.note ?? '');
    _colorArgb = c?.colorArgb ?? AppIcons.paletteColors.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.existing == null
                      ? context.tr('Новый клиент', 'New Client')
                      : context.tr('Профиль клиента', 'Client Profile'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (widget.existing != null)
                  IconButton(
                    tooltip: context.tr('Удалить клиента', 'Delete client'),
                    color: theme.colorScheme.error,
                    onPressed: () async {
                      await ref
                          .read(ledgerRepositoryProvider)
                          .deleteClient(widget.existing!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('Имя клиента', 'Client name'),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: context.tr(
                  'Телефон / Telegram (необязательно)',
                  'Phone / Telegram (optional)',
                ),
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: context.tr(
                  'Заметка о клиенте / услуге',
                  'Note about client / service',
                ),
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 12),
            ColorPalettePicker(
              selectedColor: _colorArgb,
              onSelected: (c) => setState(() => _colorArgb = c),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final name = _nameCtrl.text.trim();
                if (name.isEmpty) {
                  setState(
                    () => _errorText = context.tr(
                      'Введите имя клиента.',
                      'Enter client name.',
                    ),
                  );
                  return;
                }
                final existingClients =
                    ref.read(clientsProvider).value ?? const <Client>[];
                final duplicate = ClientContactHelper.findDuplicateClient(
                  clients: existingClients,
                  name: name,
                  phone: _phoneCtrl.text,
                  excludeClientId: widget.existing?.id,
                );
                if (duplicate != null) {
                  final useExisting = await showDialog<bool>(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      icon: const Icon(Icons.people_outline_rounded),
                      title: Text(
                        dialogCtx.tr(
                          'Похожий клиент уже есть',
                          'Similar client already exists',
                        ),
                      ),
                      content: Text(
                        dialogCtx.tr(
                          'В базе уже найден клиент «${duplicate.name}»${duplicate.phone != null ? ' (${duplicate.phone})' : ''}. Чтобы не плодить дубли, можно выбрать его или всё равно сохранить новую карточку.',
                          'A matching client "${duplicate.name}"${duplicate.phone != null ? ' (${duplicate.phone})' : ''} already exists. Use the existing profile to avoid duplicates or save anyway?',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(false),
                          child: Text(
                            dialogCtx.tr('Всё равно сохранить', 'Save anyway'),
                          ),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(true),
                          child: Text(
                            dialogCtx.tr(
                              'Выбрать существующего',
                              'Use existing',
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (!context.mounted) return;
                  if (useExisting == null) return;
                  if (useExisting) {
                    Navigator.of(context).pop(duplicate);
                    return;
                  }
                }
                HapticFeedback.lightImpact().ignore();
                final saved =
                    await ref.read(ledgerRepositoryProvider).upsertClient(
                          id: widget.existing?.id,
                          name: name,
                          phone: _phoneCtrl.text,
                          note: _noteCtrl.text,
                          colorArgb: _colorArgb,
                        );
                if (context.mounted) Navigator.of(context).pop(saved);
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(context.tr('Сохранить клиента', 'Save Client')),
            ),
          ],
        ),
      ),
    );
  }
}
