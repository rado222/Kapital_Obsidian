import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/config/app_build_info.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/backup_preview.dart';
import 'package:kapital/domain/models/cloud_sync_state.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/kapital_logo.dart';
import 'package:kapital/ui/features/settings/cloud_sync_sheet.dart';
import 'package:share_plus/share_plus.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeCodeProvider).value ?? 'ru';
    final themeMode = ref.watch(themeModeProvider);
    final themePreset = ref.watch(themePresetProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final appLockEnabled = ref.watch(appLockEnabledProvider).value ?? false;
    final cloudSyncState = ref.watch(cloudSyncControllerProvider);
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final reminderMinutes =
        ref.watch(appointmentReminderMinutesProvider).value ?? 0;
    final preRestoreInfo = ref.watch(preRestoreBackupInfoProvider).value;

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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('Палитра интерфейса', 'Interface Palette'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final preset in AppThemePreset.values)
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                avatar: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: Color(preset.previewArgb),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.5),
                                      width: 1,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  preset.localizedName(isEn: context.isEn),
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: themePreset == preset,
                                onSelected: (_) {
                                  unawaited(HapticFeedback.selectionClick());
                                  unawaited(
                                    ref
                                        .read(ledgerRepositoryProvider)
                                        .setThemePresetCode(preset.key),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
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
                  SwitchListTile(
                    secondary: SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: const Color(0xFF0F766E),
                      child: Icon(
                        appLockEnabled
                            ? Icons.fingerprint_rounded
                            : Icons.lock_open_rounded,
                        size: 17,
                        color: const Color(0xFF0F766E),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Блокировка входа (Face ID / Отпечаток)',
                        'App Lock (Face ID / Fingerprint)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Запрашивать биометрию или PIN-код при открытии',
                        'Require biometrics or device passcode on launch',
                      ),
                    ),
                    value: appLockEnabled,
                    onChanged: (enable) async {
                      unawaited(HapticFeedback.selectionClick());
                      if (enable) {
                        final lockService = ref.read(appLockServiceProvider);
                        final supported = await lockService.isDeviceSupported();
                        if (!context.mounted) return;
                        if (!supported) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.tr(
                                  'На этом устройстве не настроены биометрия или PIN-код',
                                  'Biometrics or device passcode is not set up on this device',
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        final ok = await lockService.authenticate(
                          localizedReason: context.tr(
                            'Подтвердите включение блокировки входа в Капитал',
                            'Verify your identity to enable Kapital App Lock',
                          ),
                        );
                        if (!ok || !context.mounted) return;
                      }
                      await ref
                          .read(ledgerRepositoryProvider)
                          .setAppLockEnabled(enabled: enable);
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SquircleBadge(
                              size: 32,
                              radius: 9,
                              color: Color(0xFF0284C7),
                              child: Icon(
                                Icons.notifications_active_outlined,
                                size: 17,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(
                                      'Напоминания о записях',
                                      'Appointment Reminders',
                                    ),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    reminderMinutes == 0
                                        ? context.tr(
                                            'Выключены',
                                            'Disabled',
                                          )
                                        : context.tr(
                                            'Уведомлять за $reminderMinutes мин до визита',
                                            'Notify $reminderMinutes min before visit',
                                          ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final mins in const [0, 30, 60, 120])
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  mins == 0
                                      ? context.tr('Выкл', 'Off')
                                      : mins == 60
                                          ? context.tr('1 час', '1 hr')
                                          : mins == 120
                                              ? context.tr('2 часа', '2 hr')
                                              : context.tr(
                                                  '$mins мин',
                                                  '${mins}m',
                                                ),
                                  style: const TextStyle(
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                                selected: reminderMinutes == mins,
                                onSelected: (_) async {
                                  unawaited(HapticFeedback.selectionClick());
                                  if (mins > 0) {
                                    await ref
                                        .read(
                                          appointmentReminderServiceProvider,
                                        )
                                        .requestPermissions();
                                  }
                                  await ref
                                      .read(ledgerRepositoryProvider)
                                      .setAppointmentReminderMinutes(mins);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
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
                      color: cloudSyncState.isConnected
                          ? AppTheme.incomeColor(context)
                          : const Color(0xFF7C3AED),
                      child: Icon(
                        cloudSyncState.status == CloudSyncStatus.conflict
                            ? Icons.warning_amber_rounded
                            : cloudSyncState.isConnected
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_sync_rounded,
                        size: 17,
                        color: cloudSyncState.isConnected
                            ? AppTheme.incomeColor(context)
                            : const Color(0xFF7C3AED),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Облачная синхронизация (Android ↔ iPhone)',
                        'Cloud Sync (Android ↔ iPhone)',
                      ),
                    ),
                    subtitle: Text(
                      cloudSyncState.isConnected
                          ? context.tr(
                              'Подключено: ${cloudSyncState.session!.email} • rev #${cloudSyncState.session!.lastRevision}',
                              'Connected: ${cloudSyncState.session!.email} • rev #${cloudSyncState.session!.lastRevision}',
                            )
                          : context.tr(
                              'Подключить Supabase для автосинка между телефонами',
                              'Connect Supabase for automatic cross-device sync',
                            ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
                    onTap: () => showCloudSyncSheet(context),
                  ),
                  ListTile(
                    leading: SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: theme.colorScheme.primary,
                      child: Icon(
                        Icons.ios_share_rounded,
                        size: 17,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Экспорт в файл (.json)',
                        'Export backup file (.json)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Сохранить в Файлы, AirDrop или Telegram без буфера обмена',
                        'Share to Files, AirDrop, or Telegram without clipboard exposure',
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => _exportBackupFile(context, ref),
                      child: Text(context.tr('Файл', 'Export')),
                    ),
                  ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF0284C7),
                      child: Icon(
                        Icons.folder_open_rounded,
                        size: 17,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Импорт из файла (.json)',
                        'Import backup file (.json)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'С предпросмотром и автосохранением текущей базы',
                        'With validation preview and automatic pre-restore snapshot',
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => _importBackupFromFile(context, ref),
                      child: Text(context.tr('Выбрать', 'Choose')),
                    ),
                  ),
                  if (preRestoreInfo != null)
                    ListTile(
                      leading: const SquircleBadge(
                        size: 32,
                        radius: 9,
                        color: Color(0xFFD97706),
                        child: Icon(
                          Icons.history_rounded,
                          size: 17,
                          color: Color(0xFFD97706),
                        ),
                      ),
                      title: Text(
                        context.tr(
                          'Откатить к авто-копии до импорта',
                          'Rollback to pre-restore snapshot',
                        ),
                      ),
                      subtitle: Text(
                        context.tr(
                          'Сохранено ${DateFormat('dd.MM HH:mm', context.dateLocale).format(preRestoreInfo.savedAt.toLocal())}',
                          'Saved ${DateFormat('dd MMM HH:mm', context.dateLocale).format(preRestoreInfo.savedAt.toLocal())}',
                        ),
                      ),
                      trailing: OutlinedButton(
                        onPressed: () =>
                            _restorePreRestoreBackup(context, ref),
                        child: Text(context.tr('Откатить', 'Rollback')),
                      ),
                    ),
                  ListTile(
                    leading: const SquircleBadge(
                      size: 32,
                      radius: 9,
                      color: Color(0xFF64748B),
                      child: Icon(
                        Icons.content_paste_rounded,
                        size: 17,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    title: Text(
                      context.tr(
                        'Буфер обмена (JSON)',
                        'Clipboard snapshot (JSON)',
                      ),
                    ),
                    subtitle: Text(
                      context.tr(
                        'Резервный способ: скопировать или вставить текст',
                        'Fallback option: copy or paste raw JSON text',
                      ),
                    ),
                    trailing: Wrap(
                      spacing: 6,
                      children: [
                        TextButton(
                          onPressed: () => _copyBackupToClipboard(context, ref),
                          child: Text(context.tr('Копия', 'Copy')),
                        ),
                        TextButton(
                          onPressed: () =>
                              _showImportFromClipboardDialog(context, ref),
                          child: Text(context.tr('Вставить', 'Paste')),
                        ),
                      ],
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
                    const SizedBox(height: 2),
                    Text(
                      AppBuildInfo.displayVersion,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        'Локальное хранение • 33 стиля карт + PNG/GIF',
                        'Offline-first ledger • 33 card styles + PNG/GIF',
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

Future<void> _exportBackupFile(
  BuildContext context,
  WidgetRef ref,
) async {
  try {
    final renderBox = context.findRenderObject() as RenderBox?;
    final origin = renderBox != null
        ? renderBox.localToGlobal(Offset.zero) & renderBox.size
        : null;
    final jsonStr =
        await ref.read(ledgerRepositoryProvider).exportLedgerJson();
    final file =
        await ref.read(backupFileServiceProvider).writeExportFile(jsonStr);
    unawaited(HapticFeedback.lightImpact());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Kapital Backup',
        sharePositionOrigin: origin,
      ),
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Не удалось подготовить файл резервной копии',
              'Could not export backup file',
            ),
          ),
        ),
      );
    }
  }
}

Future<void> _importBackupFromFile(
  BuildContext context,
  WidgetRef ref,
) async {
  try {
    final picked = await FilePicker.pickFile(
      dialogTitle: context.tr(
        'Выберите файл резервной копии Kapital (.json)',
        'Select Kapital backup file (.json)',
      ),
      type: FileType.custom,
      allowedExtensions: const ['json', 'txt'],
    );
    if (picked == null || !context.mounted) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    if (bytes.length > 25 * 1024 * 1024) {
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
    final raw = utf8.decode(bytes).trim();
    await _confirmAndImportJson(
      context,
      ref,
      rawJson: raw,
      sourceLabel: picked.name,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Не удалось прочитать выбранный файл',
              'Failed to read the selected file',
            ),
          ),
        ),
      );
    }
  }
}

Future<void> _restorePreRestoreBackup(
  BuildContext context,
  WidgetRef ref,
) async {
  final raw = await ref.read(backupFileServiceProvider).readPreRestoreBackup();
  if (!context.mounted) return;
  if (raw == null || raw.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            'Авто-копия до импорта не найдена',
            'Pre-restore backup snapshot was not found',
          ),
        ),
      ),
    );
    return;
  }
  await _confirmAndImportJson(
    context,
    ref,
    rawJson: raw.trim(),
    sourceLabel: context.tr('авто-копия до импорта', 'pre-restore snapshot'),
    savePreRestoreCopy: false,
  );
}

Future<void> _copyBackupToClipboard(
  BuildContext context,
  WidgetRef ref,
) async {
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
          'В копию попадут балансы, операции, контакты клиентов и заметки. Буфер обмена может быть доступен другим приложениям или синхронизироваться между устройствами. Рекомендуем «Экспорт в файл». Продолжить?',
          'The backup includes balances, transactions, client contacts, and notes. Clipboard contents may be accessible to other apps or synced across devices. File export is recommended. Continue?',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: Text(dialogCtx.tr('Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: Text(dialogCtx.tr('Скопировать', 'Copy')),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final jsonStr = await ref.read(ledgerRepositoryProvider).exportLedgerJson();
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
  await _confirmAndImportJson(
    context,
    ref,
    rawJson: raw,
    sourceLabel: context.tr('буфер обмена', 'clipboard'),
  );
}

Future<void> _confirmAndImportJson(
  BuildContext context,
  WidgetRef ref, {
  required String rawJson,
  required String sourceLabel,
  bool savePreRestoreCopy = true,
}) async {
  final repo = ref.read(ledgerRepositoryProvider);
  final BackupPreview preview;
  try {
    preview = repo.inspectLedgerJson(rawJson);
  } on FormatException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Некорректный бэкап: ${e.message}',
              'Invalid backup: ${e.message}',
            ),
          ),
        ),
      );
    }
    return;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Нет корректного JSON-слепка Kapital',
              'Not a valid Kapital JSON backup',
            ),
          ),
        ),
      );
    }
    return;
  }

  final exportedLabel = preview.exportedAt == null
      ? null
      : DateFormat('dd.MM.yyyy HH:mm', context.dateLocale)
          .format(preview.exportedAt!.toLocal());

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
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dialogCtx.tr(
                  'Источник: $sourceLabel',
                  'Source: $sourceLabel',
                ),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (exportedLabel != null) ...[
                const SizedBox(height: 2),
                Text(
                  dialogCtx.tr(
                    'Дата слепка: $exportedLabel',
                    'Snapshot date: $exportedLabel',
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                dialogCtx.tr(
                  '• Счетов: ${preview.accountsCount}\n'
                  '• Операций: ${preview.transactionsCount}\n'
                  '• Клиентов: ${preview.clientsCount}\n'
                  '• Записей календаря: ${preview.appointmentsCount}\n'
                  '• Задач: ${preview.tasksCount}\n'
                  '• Заметок: ${preview.notesCount}\n'
                  '• Бюджетов: ${preview.budgetsCount}',
                  '• Wallets: ${preview.accountsCount}\n'
                  '• Transactions: ${preview.transactionsCount}\n'
                  '• Clients: ${preview.clientsCount}\n'
                  '• Appointments: ${preview.appointmentsCount}\n'
                  '• Tasks: ${preview.tasksCount}\n'
                  '• Notes: ${preview.notesCount}\n'
                  '• Budgets: ${preview.budgetsCount}',
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (savePreRestoreCopy) ...[
                const SizedBox(height: 10),
                Text(
                  dialogCtx.tr(
                    'Перед заменой текущая база будет автоматически сохранена для быстрого отката.',
                    'Your current database will be saved automatically before replacement for quick rollback.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (preview.warnings.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  dialogCtx.tr('Замечания проверки:', 'Validation notices:'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: const Color(0xFFD97706),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                for (final warning in preview.warnings)
                  Text(
                    '• $warning',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFD97706),
                    ),
                  ),
              ],
            ],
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
    if (savePreRestoreCopy) {
      final currentSnapshot = await repo.exportLedgerJson();
      await ref
          .read(backupFileServiceProvider)
          .savePreRestoreSnapshot(currentSnapshot);
    }
    await repo.importLedgerJson(rawJson);
    ref.invalidate(preRestoreBackupInfoProvider);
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
