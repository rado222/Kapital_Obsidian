import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/data/remote/cloud_sync_service.dart';
import 'package:kapital/domain/models/cloud_sync_state.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

/// Opens the Supabase cloud sync setup & management modal sheet.
Future<void> showCloudSyncSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _CloudSyncSheet(),
  );
}

const String _supabaseSetupSql = '''
create table if not exists public.kapital_vaults (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null default 1,
  device_name text not null default '',
  updated_at timestamptz not null default now(),
  payload_json jsonb not null
);

alter table public.kapital_vaults enable row level security;

create policy "Users manage own vault"
  on public.kapital_vaults
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
''';

class _CloudSyncSheet extends ConsumerStatefulWidget {
  const _CloudSyncSheet();

  @override
  ConsumerState<_CloudSyncSheet> createState() => _CloudSyncSheetState();
}

class _CloudSyncSheetState extends ConsumerState<_CloudSyncSheet> {
  final _urlCtrl = TextEditingController();
  final _anonKeyCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final TextEditingController _deviceCtrl;
  bool _createAccount = false;
  bool _obscurePassword = true;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _deviceCtrl = TextEditingController(
      text: CloudSyncService.defaultDeviceName(),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _anonKeyCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _deviceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final syncState = ref.watch(cloudSyncControllerProvider);
    final pendingCount = ref.watch(pendingSyncCountProvider).value ?? 0;
    final isBusy = syncState.status == CloudSyncStatus.syncing;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        2,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.cloud_sync_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      'Облачная синхронизация',
                      'Cloud Sync (Android ↔ iPhone)',
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Синхронизирует счета, операции, клиентов, календарь и заметки между Android и iPhone через твой личный проект Supabase с изоляцией RLS.',
                'Syncs wallets, entries, clients, bookings, and notes across Android & iPhone through your private Supabase project with RLS.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            if (syncState.isConnected)
              _buildConnectedBody(
                context,
                syncState: syncState,
                pendingCount: pendingCount,
                isBusy: isBusy,
              )
            else
              _buildConnectForm(context, isBusy: isBusy),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectedBody(
    BuildContext context, {
    required CloudSyncState syncState,
    required int pendingCount,
    required bool isBusy,
  }) {
    final theme = Theme.of(context);
    final session = syncState.session!;
    final lastSyncedLabel = session.lastSyncedAt == null
        ? context.tr('Ещё не синхронизировано', 'Not synced yet')
        : DateFormat('dd.MM.yyyy HH:mm', context.dateLocale)
            .format(session.lastSyncedAt!.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.secondaryGroupedSurface(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.hairlineColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    syncState.status == CloudSyncStatus.error
                        ? Icons.error_outline_rounded
                        : syncState.status == CloudSyncStatus.conflict
                            ? Icons.warning_amber_rounded
                            : Icons.cloud_done_rounded,
                    size: 18,
                    color: syncState.status == CloudSyncStatus.error
                        ? theme.colorScheme.error
                        : syncState.status == CloudSyncStatus.conflict
                            ? const Color(0xFFD97706)
                            : AppTheme.incomeColor(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      session.email.isEmpty ? session.supabaseUrl : session.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'rev #${session.lastRevision}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${context.tr('Устройство', 'Device')}: ${session.deviceName} • '
                '${context.tr('Обновлено', 'Updated')}: $lastSyncedLabel',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                pendingCount == 0
                    ? context.tr(
                        'Все локальные изменения отправлены',
                        'All local changes are synced',
                      )
                    : context.tr(
                        'Ожидает отправки: $pendingCount изм.',
                        'Pending local changes: $pendingCount',
                      ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: pendingCount > 0
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight:
                      pendingCount > 0 ? FontWeight.w700 : FontWeight.w400,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ),
        if (syncState.status == CloudSyncStatus.conflict &&
            syncState.remoteConflict != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFD97706).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFD97706).withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'Обнаружены изменения на обоих устройствах',
                    'Changes detected on both devices',
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'В облаке версия rev #${syncState.remoteConflict!.revision} (${syncState.remoteConflict!.deviceName.isEmpty ? 'другое устройство' : syncState.remoteConflict!.deviceName}), а на этом телефоне есть неотправленные правки. Выбери, какую версию оставить:',
                    'Cloud has rev #${syncState.remoteConflict!.revision} (${syncState.remoteConflict!.deviceName.isEmpty ? 'another device' : syncState.remoteConflict!.deviceName}), while this device has local edits. Choose which version to keep:',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: isBusy
                            ? null
                            : () => ref
                                .read(cloudSyncControllerProvider.notifier)
                                .syncNow(
                                  resolution: CloudSyncResolution.useCloudPull,
                                ),
                        child: Text(
                          context.tr('Взять из облака', 'Use Cloud'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: isBusy
                            ? null
                            : () => ref
                                .read(cloudSyncControllerProvider.notifier)
                                .syncNow(
                                  resolution: CloudSyncResolution.keepLocalPush,
                                ),
                        child: Text(
                          context.tr('Отправить мою', 'Keep This Device'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (syncState.errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            syncState.errorMessage!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            context.tr(
              'Автосинхронизация',
              'Automatic background sync',
            ),
          ),
          subtitle: Text(
            context.tr(
              'При возвращении в приложение и после изменений',
              'On app resume and shortly after edits',
            ),
          ),
          value: session.autoSyncEnabled,
          onChanged: (v) => ref
              .read(cloudSyncControllerProvider.notifier)
              .setAutoSyncEnabled(enabled: v),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: isBusy
              ? null
              : () {
                  unawaited(HapticFeedback.lightImpact());
                  unawaited(
                    ref.read(cloudSyncControllerProvider.notifier).syncNow(),
                  );
                },
          icon: isBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync_rounded, size: 18),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              isBusy
                  ? context.tr('Синхронизация...', 'Syncing...')
                  : context.tr('Синхронизировать сейчас', 'Sync Now'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
          onPressed: isBusy
              ? null
              : () async {
                  await ref
                      .read(cloudSyncControllerProvider.notifier)
                      .disconnect();
                },
          icon: const Icon(Icons.cloud_off_rounded, size: 18),
          label: Text(
            context.tr(
              'Отключить облачную синхронизацию',
              'Disconnect Cloud Sync',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConnectForm(BuildContext context, {required bool isBusy}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment<bool>(
              value: false,
              label: Text(context.tr('Войти', 'Sign In')),
            ),
            ButtonSegment<bool>(
              value: true,
              label: Text(context.tr('Создать аккаунт', 'Sign Up')),
            ),
          ],
          selected: {_createAccount},
          onSelectionChanged: (s) => setState(() => _createAccount = s.first),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Supabase Project URL',
            hintText: 'https://your-project.supabase.co',
            prefixIcon: Icon(Icons.link_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _anonKeyCtrl,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Supabase Anon Key',
            hintText: 'eyJhbGciOi...',
            prefixIcon: Icon(Icons.vpn_key_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: context.tr('Email аккаунта', 'Account Email'),
            prefixIcon: const Icon(Icons.mail_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            labelText: context.tr('Пароль (от 6 символов)', 'Password (6+ chars)'),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _deviceCtrl,
          decoration: InputDecoration(
            labelText: context.tr(
              'Имя этого устройства',
              'This device label',
            ),
            hintText: 'Samsung / iPhone',
            prefixIcon: const Icon(Icons.smartphone_rounded),
          ),
        ),
        if (_formError != null) ...[
          const SizedBox(height: 10),
          Text(
            _formError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: isBusy ? null : _submitConnect,
          icon: isBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_upload_outlined, size: 18),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              isBusy
                  ? context.tr('Подключаем...', 'Connecting...')
                  : _createAccount
                      ? context.tr('Создать и синхронизировать', 'Create & Sync')
                      : context.tr('Подключить и синхронизировать', 'Connect & Sync'),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            unawaited(HapticFeedback.selectionClick());
            await Clipboard.setData(const ClipboardData(text: _supabaseSetupSql));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.tr(
                      'SQL для создания таблицы kapital_vaults скопирован',
                      'SQL for creating kapital_vaults table copied',
                    ),
                  ),
                ),
              );
            }
          },
          icon: const Icon(Icons.code_rounded, size: 16),
          label: Text(
            context.tr(
              'Скопировать SQL для Supabase',
              'Copy Supabase SQL Setup',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submitConnect() async {
    setState(() => _formError = null);
    final error = await ref.read(cloudSyncControllerProvider.notifier).connect(
          supabaseUrl: _urlCtrl.text,
          anonKey: _anonKeyCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          createAccount: _createAccount,
          deviceName: _deviceCtrl.text,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _formError = error);
    }
  }
}
