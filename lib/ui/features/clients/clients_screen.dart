import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/client_contact_actions.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/planner/planner_modals.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

enum _ClientFilter { all, top, dormant }

class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key});

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  String _search = '';
  _ClientFilter _filter = _ClientFilter.all;

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(clientRevenueStatsProvider);
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final privacyHidden = ref.watch(privacyModeProvider);
    final theme = Theme.of(context);
    final now = DateTime.now();

    var totalFromAllClients = Money.zero(baseCurrency);
    var dormantCount = 0;
    for (final s in stats) {
      totalFromAllClients += s.totalRevenueInBase;
      final last = s.lastVisitAt;
      if (last != null && now.difference(last).inDays >= 21) {
        dormantCount++;
      }
    }

    final filtered = stats.where((s) {
      if (_filter == _ClientFilter.top && s.totalRevenueInBase.minorUnits <= 0) {
        return false;
      }
      if (_filter == _ClientFilter.dormant) {
        final last = s.lastVisitAt;
        if (last == null || now.difference(last).inDays < 21) return false;
      }
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return s.client.name.toLowerCase().contains(q) ||
          (s.client.phone?.toLowerCase().contains(q) ?? false) ||
          (s.client.note?.toLowerCase().contains(q) ?? false);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.navClients,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Прайс услуг', 'Service price list'),
            onPressed: () => context.push('/services'),
            icon: const Icon(Icons.design_services_outlined),
          ),
          SettingsActionButton(onTap: () => context.push('/settings')),
          CompactCurrencyChip(
            currency: baseCurrency,
            onTap: () => showCurrencySwitcherSheet(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: ListView(
            physics: AppTheme.scrollPhysics,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 112),
            children: [
              TactileGradientCard(
                borderRadius: 18,
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                colors: [
                  theme.colorScheme.primary,
                  Color.lerp(
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                    0.55,
                  )!,
                ],
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Доход от клиентов (${stats.length})',
                              'Client Revenue (${stats.length})',
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatMaskedAmount(
                                totalFromAllClients,
                                hidden: privacyHidden,
                                showPlusSign: true,
                              ),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    GlassActionPill(
                      icon: Icons.person_add_alt_1_rounded,
                      label: context.tr('Клиент', 'Client'),
                      onTap: () => showClientEditorSheet(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v.trim()),
                      decoration: InputDecoration(
                        hintText: context.tr(
                          'Поиск клиента...',
                          'Search client...',
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => showScheduleAppointmentSheet(context),
                    icon: const Icon(Icons.event_available_rounded, size: 16),
                    label: Text(context.tr('Записать', 'Book')),
                  ),
                ],
              ),
              if (stats.isNotEmpty) ...[
                const SizedBox(height: 10),
                AppleSlidingToggle<_ClientFilter>(
                  compact: true,
                  segments: [
                    (
                      value: _ClientFilter.all,
                      label: context.tr('Все (${stats.length})', 'All (${stats.length})'),
                      icon: null,
                    ),
                    (
                      value: _ClientFilter.top,
                      label: context.tr('С оплатами', 'Paying'),
                      icon: null,
                    ),
                    (
                      value: _ClientFilter.dormant,
                      label: dormantCount > 0
                          ? context.tr(
                              'Давно не были ($dormantCount)',
                              '21d+ away ($dormantCount)',
                            )
                          : context.tr('Давно не были', '21d+ away'),
                      icon: null,
                    ),
                  ],
                  selected: _filter,
                  onChanged: (val) => setState(() => _filter = val),
                ),
              ],
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.people_outline_rounded,
                          size: 28,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _filter == _ClientFilter.dormant
                                ? context.tr(
                                    'Все активные клиенты были у вас недавно.',
                                    'All active clients visited recently.',
                                  )
                                : context.tr(
                                    'Добавьте клиента, чтобы отслеживать записи и сумму принесённого дохода.',
                                    'Add a client to track bookings and revenue brought in.',
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final stat in filtered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: PressScale(
                      onTap: () => _showClientVisitsSheet(context, ref, stat),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SquircleBadge(
                                    size: 36,
                                    radius: 11,
                                    color: Color(stat.client.colorArgb),
                                    fillAlpha: 0.15,
                                    child: Text(
                                      stat.client.initials,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(stat.client.colorArgb),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stat.client.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          [
                                            '${context.tr('Оплат', 'Paid')}: ${stat.paymentCount}',
                                            if (stat.upcomingCount > 0)
                                              '${context.tr('Записей', 'Booked')}: ${stat.upcomingCount}',
                                            if (stat.lastVisitAt != null)
                                              '${context.tr('Был', 'Last')} ${FriendlyTime.formatVisitAgo(context, stat.lastVisitAt!)}',
                                          ].join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatMaskedAmount(
                                          stat.totalRevenueInBase,
                                          hidden: privacyHidden,
                                          showPlusSign: true,
                                        ),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.incomeColor(context),
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      SizedBox(
                                        height: 26,
                                        child: FilledButton.tonal(
                                          style: FilledButton.styleFrom(
                                            minimumSize: Size.zero,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            textStyle: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: () =>
                                              showScheduleAppointmentSheet(
                                            context,
                                            preselectedClient: stat.client,
                                          ),
                                          child: Text(
                                            context.tr('+ Запись', '+ Book'),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (stat.upcomingAppointments.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    for (final appt
                                        in stat.upcomingAppointments.take(3))
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme
                                              .colorScheme.primaryContainer
                                              .withValues(alpha: 0.65),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${FriendlyTime.formatDateTime(context, appt.scheduledAt)} • ${appt.serviceTitle}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: theme
                                                .colorScheme.onPrimaryContainer,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                    if (stat.upcomingAppointments.length > 3)
                                      Text(
                                        context.tr(
                                          '+ ещё ${stat.upcomingAppointments.length - 3}',
                                          '+${stat.upcomingAppointments.length - 3} more',
                                        ),
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showClientVisitsSheet(
    BuildContext context,
    WidgetRef ref,
    ClientRevenueStat stat,
  ) async {
    final allAccounts =
        ref.read(allAccountsProvider).value ?? const <Account>[];
    final accountsMap = {for (final a in allAccounts) a.id: a};

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Color(stat.client.colorArgb)
                          .withValues(alpha: 0.18),
                      child: Text(
                        stat.client.initials,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(stat.client.colorArgb),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stat.client.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            [
                              if (stat.client.phone != null) stat.client.phone!,
                              '${sheetCtx.tr('Принёс', 'Paid')}: ${stat.totalRevenueInBase.format(showPlusSign: true)}',
                              if (stat.paymentCount > 0)
                                '${sheetCtx.tr('Ср. чек', 'Avg')}: ${stat.averagePaymentInBase.format(omitZeroDecimals: true)}',
                            ].join(' • '),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: sheetCtx.tr(
                        'Скопировать приглашение / чек',
                        'Copy summary / invite',
                      ),
                      onPressed: () async {
                        final msg = stat.nextAppointment != null
                            ? sheetCtx.tr(
                                '${stat.client.name}, напоминаем о записи ${DateFormat('d MMMM в HH:mm', 'ru_RU').format(stat.nextAppointment!.scheduledAt)} (${stat.nextAppointment!.serviceTitle}).',
                                '${stat.client.name}, reminder for your appointment on ${DateFormat('MMM d at HH:mm', 'en_US').format(stat.nextAppointment!.scheduledAt)} (${stat.nextAppointment!.serviceTitle}).',
                              )
                            : sheetCtx.tr(
                                '${stat.client.name}, спасибо за ваши визиты! Буду рад подобрать удобное время для следующей записи.',
                                '${stat.client.name}, thank you for your visits! Happy to book your next session whenever convenient.',
                              );
                        await Clipboard.setData(ClipboardData(text: msg));
                        if (sheetCtx.mounted) {
                          ScaffoldMessenger.of(sheetCtx).showSnackBar(
                            SnackBar(
                              content: Text(
                                sheetCtx.tr(
                                  'Текст сообщения скопирован',
                                  'Message copied to clipboard',
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.ios_share_rounded, size: 20),
                    ),
                    IconButton(
                      tooltip: sheetCtx.tr(
                        'Редактировать профиль',
                        'Edit profile',
                      ),
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        showClientEditorSheet(
                          this.context,
                          existing: stat.client,
                        );
                      },
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClientContactActionBar(contactText: stat.client.phone),
                if (stat.client.phone != null &&
                    stat.client.phone!.trim().isNotEmpty)
                  const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    showScheduleAppointmentSheet(
                      this.context,
                      preselectedClient: stat.client,
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    sheetCtx.tr(
                      'Новая запись для клиента',
                      'New Booking for Client',
                    ),
                  ),
                ),
                if (stat.incomeTransactions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  InsetGroupedSection(
                    header: sheetCtx.tr(
                      'История оплат (${stat.incomeTransactions.length})',
                      'Payment History (${stat.incomeTransactions.length})',
                    ),
                    children: [
                      for (final tx in stat.incomeTransactions)
                        ListTile(
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            showNewTransactionSheet(
                              this.context,
                              existingTransaction: tx,
                            );
                          },
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppTheme.incomeColor(sheetCtx)
                                .withValues(alpha: 0.14),
                            child: Icon(
                              Icons.payments_rounded,
                              size: 16,
                              color: AppTheme.incomeColor(sheetCtx),
                            ),
                          ),
                          title: Text(
                            tx.note?.isNotEmpty == true
                                ? tx.note!
                                : sheetCtx.tr('Оплата клиента', 'Client payment'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            [
                              FriendlyTime.formatDateTime(sheetCtx, tx.occurredAt),
                              if (accountsMap[tx.accountId] != null)
                                accountsMap[tx.accountId]!.name,
                            ].join(' • '),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                          trailing: Text(
                            tx.amount.format(showPlusSign: true),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.incomeColor(sheetCtx),
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                InsetGroupedSection(
                  header: sheetCtx.tr(
                    'Все даты и визиты (${stat.allAppointments.length})',
                    'All Dates & Visits (${stat.allAppointments.length})',
                  ),
                  children: stat.allAppointments.isEmpty
                      ? [
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              sheetCtx.tr(
                                'Записей пока нет.',
                                'No appointments yet.',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ]
                      : [
                          for (final appt in stat.allAppointments)
                            ListTile(
                              title: Text(
                                FriendlyTime.formatDateTime(
                                  sheetCtx,
                                  appt.scheduledAt,
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                              subtitle: Text(
                                '${appt.serviceTitle} • ${appt.price.format()}',
                                style: const TextStyle(
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip:
                                        sheetCtx.tr('Повторить', 'Repeat'),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.of(sheetCtx).pop();
                                      showScheduleAppointmentSheet(
                                        this.context,
                                        preselectedClient: stat.client,
                                        initialDate: appt.scheduledAt.add(
                                          const Duration(days: 7),
                                        ),
                                        initialTime: TimeOfDay.fromDateTime(
                                          appt.scheduledAt,
                                        ),
                                        initialServiceTitle: appt.serviceTitle,
                                        initialPriceMinor: appt.priceMinor,
                                        initialCurrency: appt.currency,
                                        isRepeat: true,
                                      );
                                    },
                                    icon:
                                        const Icon(Icons.repeat_rounded, size: 18),
                                  ),
                                  if (appt.status == AppointmentStatus.completed)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 20,
                                      color: AppTheme.incomeColor(context),
                                    )
                                  else
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 30),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.of(sheetCtx).pop();
                                        showCompleteAppointmentPaymentDialog(
                                          this.context,
                                          appointment: appt,
                                          clientName: stat.client.name,
                                        );
                                      },
                                      child: Text(
                                        sheetCtx.tr('Оплатил', 'Paid'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}


/// Service price list used when creating client appointments.
class ServiceCatalogScreen extends ConsumerWidget {
  const ServiceCatalogScreen({super.key});

  Future<void> _editService(
    BuildContext context,
    WidgetRef ref, {
    ServiceOffering? existing,
  }) async {
    final service = await showDialog<ServiceOffering>(
      context: context,
      builder: (_) => _ServiceEditorDialog(existing: existing),
    );
    if (service == null || !context.mounted) return;

    await ref.read(ledgerRepositoryProvider).upsertService(service);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Услуга сохранена', 'Service saved')),
        ),
      );
    }
  }

  Future<void> _deleteService(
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
            '«${service.name}» исчезнет из прайса. Уже созданные записи и история оплат сохранятся.',
            '“${service.name}” will be removed from the price list. Existing appointments and payment history will remain.',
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
    if (confirmed != true || !context.mounted) return;
    await ref.read(ledgerRepositoryProvider).deleteService(service.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Прайс услуг', 'Service price list')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editService(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('Добавить услугу', 'Add service')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: servicesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.tr(
                    'Не удалось загрузить список услуг: $error',
                    'Could not load services: $error',
                  ),
                ),
              ),
            ),
            data: (services) {
              if (services.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.design_services_outlined,
                          size: 44,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(
                            'Добавьте услуги и их цены',
                            'Add your services and prices',
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(
                            'При записи клиента можно будет выбрать услугу из прайса. Название, цена и длительность подставятся автоматически.',
                            'When booking a client, select a service from the price list. Its name, price, and duration will be filled in automatically.',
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
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 104),
                itemCount: services.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final service = services[index];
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
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        [
                          '${service.durationMinutes} ${context.tr('мин.', 'min.')}',
                          if (service.description != null &&
                              service.description!.isNotEmpty)
                            service.description!,
                        ].join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            service.price.format(omitZeroDecimals: true),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: context.tr('Действия', 'Actions'),
                            onSelected: (action) {
                              if (action == 'edit') {
                                _editService(
                                  context,
                                  ref,
                                  existing: service,
                                );
                              } else if (action == 'delete') {
                                _deleteService(context, ref, service);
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
                        ],
                      ),
                      onTap: () => _editService(
                        context,
                        ref,
                        existing: service,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ServiceEditorDialog extends StatefulWidget {
  const _ServiceEditorDialog({this.existing});

  final ServiceOffering? existing;

  @override
  State<_ServiceEditorDialog> createState() => _ServiceEditorDialogState();
}

class _ServiceEditorDialogState extends State<_ServiceEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late Currency _currency;

  @override
  void initState() {
    super.initState();
    final service = widget.existing;
    _currency = service?.currency ?? CurrencyCatalog.rub;
    _nameController = TextEditingController(text: service?.name ?? '');
    _descriptionController =
        TextEditingController(text: service?.description ?? '');
    _priceController = TextEditingController(
      text: service == null
          ? ''
          : Money(
              minorUnits: service.priceMinor,
              currency: service.currency,
            ).toPlainInputString(),
    );
    _durationController = TextEditingController(
      text: (service?.durationMinutes ?? 60).toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final price = Money.tryParse(_priceController.text.trim(), _currency);
    final duration = int.tryParse(_durationController.text.trim());
    if (price == null || price.minorUnits < 0 || duration == null) return;

    final existing = widget.existing;
    Navigator.of(context).pop(
      ServiceOffering(
        id: existing?.id ?? IdGenerator.newId(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        priceMinor: price.minorUnits,
        currency: _currency,
        durationMinutes: duration,
        isActive: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? context.tr('Новая услуга', 'New service')
            : context.tr('Изменить услугу', 'Edit service'),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr('Название услуги', 'Service name'),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? context.tr('Введите название', 'Enter a service name')
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Описание (необязательно)',
                    'Description (optional)',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('Цена', 'Price'),
                      ),
                      validator: (value) {
                        final parsed = Money.tryParse(
                          value?.trim() ?? '',
                          _currency,
                        );
                        if (parsed == null || parsed.minorUnits < 0) {
                          return context.tr(
                            'Проверьте цену',
                            'Enter a valid price',
                          );
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    child: DropdownButtonFormField<Currency>(
                      initialValue: _currency,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: context.tr('Валюта', 'Currency'),
                      ),
                      items: CurrencyCatalog.supported
                          .map(
                            (currency) => DropdownMenuItem(
                              value: currency,
                              child: Text(currency.code),
                            ),
                          )
                          .toList(),
                      onChanged: (currency) {
                        if (currency != null) {
                          setState(() => _currency = currency);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Длительность (минуты)',
                    'Duration (minutes)',
                  ),
                ),
                validator: (value) {
                  final duration = int.tryParse(value?.trim() ?? '');
                  if (duration == null || duration < 5 || duration > 1440) {
                    return context.tr(
                      'От 5 до 1440 минут',
                      'Enter 5 to 1440 minutes',
                    );
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(context.tr('Сохранить', 'Save')),
        ),
      ],
    );
  }
}
