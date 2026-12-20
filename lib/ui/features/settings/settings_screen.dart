import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/kapital_logo.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeCodeProvider).value ?? 'ru';
    final themeMode = ref.watch(themeModeProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            physics: AppTheme.scrollPhysics,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 56),
            children: [
              InsetGroupedSection(
                header: l10n.languageTitle,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.languageSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppleSlidingToggle<String>(
                          compact: true,
                          segments: const [
                            (
                              value: 'ru',
                              label: 'Русский',
                              icon: Icons.language_rounded,
                            ),
                            (
                              value: 'en',
                              label: 'English',
                              icon: Icons.public_rounded,
                            ),
                          ],
                          selected: localeCode == 'en' ? 'en' : 'ru',
                          onChanged: (code) async {
                            await ref
                                .read(ledgerRepositoryProvider)
                                .setLocaleCode(code);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InsetGroupedSection(
                header: context.tr('Оформление и приватность', 'Appearance & Privacy'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: AppleSlidingToggle<ThemeMode>(
                      compact: true,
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
                      selected: themeMode,
                      onChanged: (mode) =>
                          ref.read(themeModeProvider.notifier).setMode(mode),
                    ),
                  ),
                  SwitchListTile(
                    secondary: SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: theme.colorScheme.primary,
                      child: Icon(
                        privacyHidden
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 17,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      context.tr('Скрывать суммы баланса', 'Mask account balances'),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Удобно, когда показываете экран клиенту',
                        'Helpful when showing the screen to clients',
                      ),
                    ),
                    value: privacyHidden,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      ref.read(privacyModeProvider.notifier).setHidden(v);
                    },
                  ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF007AFF),
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        size: 17,
                        color: Color(0xFF007AFF),
                      ),
                    ),
                    title: Text(l10n.baseCurrency),
                    subtitle: Text(
                      '${baseCurrency.localizedName(localeCode)} (${baseCurrency.code})',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
                    onTap: () => showCurrencySwitcherSheet(context),
                  ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF16A34A),
                      child: Icon(
                        Icons.track_changes_rounded,
                        size: 17,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                    title: Text(
                      context.tr('Бюджеты и лимиты', 'Budgets & Limits'),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Месячные лимиты расходов по категориям',
                        'Monthly spending caps by category',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
                    onTap: () => context.push('/analytics/budgets'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InsetGroupedSection(
                header: context.tr('Планировщик', 'Planner'),
                children: [
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFFD97706),
                      child: Icon(
                        Icons.edit_note_rounded,
                        size: 17,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    title: Text(
                      context.tr('Заметки и наброски', 'Notes & Sketches'),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Свободные записи текстом и от руки пальцем',
                        'Freehand sketches and quick typed notes',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
                    onTap: () => context.push('/notes'),
                  ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF7C3AED),
                      child: Icon(
                        Icons.menu_book_rounded,
                        size: 17,
                        color: Color(0xFF7C3AED),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Инструкция по приложению',
                        'App Guide & Features',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Карточки с картинками и описанием разделов',
                        'Illustrated overview of every feature',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
                    onTap: () => context.push('/guide'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InsetGroupedSection(
                header: context.tr('Данные и резервная копия', 'Data & Backup'),
                children: [
                  ListTile(
                    leading: SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: theme.colorScheme.primary,
                      child: Icon(
                        Icons.data_object_rounded,
                        size: 17,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Экспорт слепка базы (JSON)',
                        'Export database snapshot (JSON)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Полная копия счетов, операций, клиентов, записей и заметок',
                        'Full backup of wallets, entries, clients, bookings, and notes',
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            icon: const Icon(Icons.warning_amber_rounded),
                            title: Text(
                              dialogCtx.tr(
                                'Резервная копия содержит личные данные',
                                'Backup contains sensitive data',
                              ),
                            ),
                            content: Text(
                              dialogCtx.tr(
                                'В копию попадут балансы, операции, контакты клиентов и заметки. Буфер обмена может быть доступен другим приложениям или синхронизироваться между устройствами. Продолжить?',
                                'The backup includes balances, transactions, client contacts, and notes. Clipboard contents may be accessible to other apps or synced across devices. Continue?',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(false),
                                child: Text(
                                  dialogCtx.tr('Отмена', 'Cancel'),
                                ),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(true),
                                child: Text(
                                  dialogCtx.tr('Скопировать', 'Copy'),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !context.mounted) return;
                        final jsonStr = await ref
                            .read(ledgerRepositoryProvider)
                            .exportLedgerJson();
                        await Clipboard.setData(ClipboardData(text: jsonStr));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.tr(
                                  'Полный JSON-слепок базы скопирован в буфер обмена',
                                  'Full JSON database backup copied to clipboard',
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(context.tr('Скопировать', 'Copy')),
                    ),
                  ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF0284C7),
                      child: Icon(
                        Icons.restore_rounded,
                        size: 17,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Восстановить из слепка (JSON)',
                        'Restore from snapshot (JSON)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Импортировать резервную копию из буфера обмена',
                        'Import a backup snapshot from the clipboard',
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () =>
                          _showImportFromClipboardDialog(context, ref),
                      child: Text(context.tr('Импорт', 'Import')),
                    ),
                  ),
                  ListTile(
                    leading: SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: theme.colorScheme.error,
                      child: Icon(
                        Icons.delete_forever_rounded,
                        size: 17,
                        color: theme.colorScheme.error,
                      ),
                    ),
                    title: Text(
                      l10n.resetDataTitle,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Очистить все операции, клиентов и кошельки',
                        'Erase all entries, clients, and wallets',
                      ),
                    ),
                    trailing: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      onPressed: () => showResetAllDataDialog(context, ref),
                      child: Text(l10n.resetDataButton),
                    ),
                    onTap: () => showResetAllDataDialog(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    const KapitalPrismLogo(size: 42),
                    const SizedBox(height: 8),
                    Text(
                      '${l10n.appTitle} • Editorial Obsidian',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Text(
                      context.tr(
                        'Локальное хранение • 15 скинов + PNG/GIF',
                        'Offline-first ledger • 15 skins + PNG/GIF',
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared confirmation dialog that atomically resets all local data back to starter defaults.
Future<void> showResetAllDataDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      final theme = Theme.of(dialogCtx);
      return AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: theme.colorScheme.error,
          size: 32,
        ),
        title: Text(
          dialogCtx.tr('Сбросить все данные?', 'Reset all data?'),
        ),
        content: Text(
          dialogCtx.tr(
            'Будут безвозвратно удалены все операции, клиенты, календарные записи, задачи, бюджеты и счета. Вы начнёте с чистого листа с пустыми кошельками.',
            'All transactions, clients, appointments, tasks, budgets, and wallets will be permanently deleted. You will start fresh with empty starter wallets.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(dialogCtx.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(dialogCtx.tr('Да, сбросить всё', 'Yes, reset all')),
          ),
        ],
      );
    },
  );

  if (confirmed != true) return;

  unawaited(HapticFeedback.heavyImpact());
  await ref.read(ledgerRepositoryProvider).resetAllData();
  ref.read(selectedMonthProvider.notifier).resetToCurrent();
  ref.read(selectedPlannerDateProvider.notifier).selectDay(DateTime.now());

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.resetDataSuccess)),
    );
  }
}

Future<void> _showImportFromClipboardDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final clip = await Clipboard.getData(Clipboard.kTextPlain);
  final raw = clip?.text?.trim() ?? '';
  if (!context.mounted) return;
  if (raw.length > 25 * 1024 * 1024) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            'Резервная копия слишком большая для импорта (максимум 25 МБ)',
            'Backup is too large to import (25 MB maximum)',
          ),
        ),
      ),
    );
    return;
  }

  Map<String, dynamic>? parsed;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic> &&
        decoded['app'] == 'Kapital' &&
        decoded['accounts'] is List<dynamic> &&
        decoded['transactions'] is List<dynamic>) {
      parsed = decoded;
    }
  } catch (_) {
    parsed = null;
  }

  if (parsed == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            'В буфере обмена нет корректного JSON-слепка Kapital',
            'Clipboard does not contain a valid Kapital JSON backup',
          ),
        ),
      ),
    );
    return;
  }

  final accountsCount = (parsed['accounts'] as List<dynamic>).length;
  final txCount = (parsed['transactions'] as List<dynamic>).length;
  final clientsCount = (parsed['clients'] as List<dynamic>?)?.length ?? 0;
  final notesCount = (parsed['quick_notes'] as List<dynamic>?)?.length ?? 0;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      final theme = Theme.of(dialogCtx);
      return AlertDialog(
        icon: Icon(
          Icons.restore_rounded,
          color: theme.colorScheme.primary,
          size: 32,
        ),
        title: Text(
          dialogCtx.tr('Восстановить данные из JSON?', 'Restore from JSON?'),
        ),
        content: Text(
          dialogCtx.tr(
            'Текущие локальные данные будут заменены слепком из буфера: счетов — $accountsCount, операций — $txCount, клиентов — $clientsCount, заметок — $notesCount.',
            'Current local data will be replaced with the clipboard backup: $accountsCount wallets, $txCount transactions, $clientsCount clients, $notesCount notes.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(dialogCtx.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(dialogCtx.tr('Восстановить', 'Restore')),
          ),
        ],
      );
    },
  );

  if (confirmed != true || !context.mounted) return;

  try {
    unawaited(HapticFeedback.mediumImpact());
    await ref.read(ledgerRepositoryProvider).importLedgerJson(raw);
    ref.read(selectedMonthProvider.notifier).resetToCurrent();
    ref.read(selectedPlannerDateProvider.notifier).selectDay(DateTime.now());
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Резервная копия успешно восстановлена',
              'Backup restored successfully',
            ),
          ),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Не удалось восстановить слепок: проверьте формат JSON',
              'Failed to restore backup: check JSON format',
            ),
          ),
        ),
      );
    }
  }
}
