import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/pixel_fx.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/accounts/account_detail_sheet.dart';
import 'package:kapital/ui/features/accounts/account_editor_sheet.dart';
import 'package:kapital/ui/features/planner/planner_modals.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

String formatMaskedAmount(
  Money amount, {
  required bool hidden,
  bool showPlusSign = false,
  bool omitZeroDecimals = false,
}) {
  if (hidden) return '••••• ${amount.currency.symbol}';
  return amount.format(
    showPlusSign: showPlusSign,
    omitZeroDecimals: omitZeroDecimals,
  );
}

class NetWorthHeroCard extends StatelessWidget {
  const NetWorthHeroCard({
    required this.baseCurrency,
    required this.summary,
    required this.privacyHidden,
    required this.onTogglePrivacy,
    this.skin,
    this.customSkinPath,
    this.onCustomizeSkin,
    super.key,
  });

  final Currency baseCurrency;
  final AnalyticsSummary summary;
  final bool privacyHidden;
  final VoidCallback onTogglePrivacy;
  final CardSkin? skin;
  final String? customSkinPath;
  final VoidCallback? onCustomizeSkin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);
    final hasArtwork = customSkinPath != null || (skin?.assetPath != null);
    final isGif = CardSkinCatalog.isGifPath(customSkinPath ?? skin?.assetPath);
    return TactileGradientCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      skin: skin,
      customSkinPath: customSkinPath,
      colors: isDark
          ? const [Color(0xFF151820), Color(0xFF0E1016)]
          : [
              theme.colorScheme.primary,
              Color.lerp(
                theme.colorScheme.primary,
                const Color(0xFF0B3B5A),
                0.52,
              )!,
            ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${context.l10n.totalCapital} (${baseCurrency.code})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasArtwork) ...[
                      const SizedBox(width: 6),
                      PixelFxCardBadge(isGif: isGif),
                    ],
                  ],
                ),
              ),
              if (onCustomizeSkin != null) ...[
                Material(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 30, minHeight: 30),
                    tooltip: context.tr(
                      'Скин общего капитала',
                      'Total Capital Skin',
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onCustomizeSkin!();
                    },
                    icon: Icon(
                      Icons.palette_outlined,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Material(
                color: Colors.white.withValues(alpha: 0.15),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  tooltip: context.tr(
                    privacyHidden ? 'Показать суммы' : 'Скрыть суммы',
                    privacyHidden ? 'Show amounts' : 'Hide amounts',
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onTogglePrivacy();
                  },
                  icon: Icon(
                    privacyHidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: FittedBox(
              key: ValueKey('${privacyHidden}_${summary.totalNetWorth.minorUnits}'),
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMaskedAmount(summary.totalNetWorth, hidden: privacyHidden),
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
          if (!summary.periodNetFlow.isZero) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: summary.periodNetFlow.isNegative
                          ? const Color(0xFFFF8A80)
                          : const Color(0xFF69F0AE),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.tr(
                        '${formatMaskedAmount(summary.periodNetFlow, hidden: privacyHidden, showPlusSign: true, omitZeroDecimals: true)} за месяц',
                        '${formatMaskedAmount(summary.periodNetFlow, hidden: privacyHidden, showPlusSign: true, omitZeroDecimals: true)} this month',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassActionPill(
                  icon: Icons.arrow_upward_rounded,
                  label: TransactionKind.expense.label(context.isEn),
                  onTap: () => showNewTransactionSheet(
                    context,
                    initialKind: TransactionKind.expense,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassActionPill(
                  icon: Icons.arrow_downward_rounded,
                  label: TransactionKind.income.label(context.isEn),
                  onTap: () => showNewTransactionSheet(
                    context,
                    initialKind: TransactionKind.income,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassActionPill(
                  icon: Icons.swap_horiz_rounded,
                  label: context.l10n.transfer,
                  onTap: () => showNewTransactionSheet(
                    context,
                    initialKind: TransactionKind.transfer,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class UnpaidVisitsBanner extends StatelessWidget {
  const UnpaidVisitsBanner({
    required this.unpaidPast,
    required this.clientsMap,
    super.key,
  });

  final List<ClientAppointment> unpaidPast;
  final Map<String, Client> clientsMap;

  @override
  Widget build(BuildContext context) {
    if (unpaidPast.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final first = unpaidPast.first;
    final clientName =
        clientsMap[first.clientId]?.name ?? context.tr('Клиент', 'Client');
    final warnColor = AppTheme.warningColor(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: BoxDecoration(
        color: warnColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: warnColor.withValues(alpha: 0.32), width: 0.8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: warnColor.withValues(alpha: 0.18),
            child: Icon(Icons.notifications_active_rounded, size: 18, color: warnColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unpaidPast.length == 1
                      ? context.tr(
                          'Ждёт оплаты: $clientName',
                          'Awaiting payment: $clientName',
                        )
                      : context.tr(
                          'Незакрытых оплат: ${unpaidPast.length}',
                          'Unpaid visits: ${unpaidPast.length}',
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${first.serviceTitle} • ${first.price.format()} • ${FriendlyTime.formatDateTime(context, first.scheduledAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: warnColor.withValues(alpha: 0.2),
              foregroundColor: warnColor,
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              showCompleteAppointmentPaymentDialog(
                context,
                appointment: first,
                clientName: clientName,
              );
            },
            child: Text(context.tr('Оплатил', 'Paid')),
          ),
        ],
      ),
    );
  }
}

class WalletStripCarousel extends StatelessWidget {
  const WalletStripCarousel({
    required this.accounts,
    required this.baseCurrency,
    required this.rateTable,
    required this.privacyHidden,
    this.accountSkins = const <String, String>{},
    super.key,
  });

  final List<Account> accounts;
  final Currency baseCurrency;
  final ExchangeRateTable rateTable;
  final bool privacyHidden;
  final Map<String, String> accountSkins;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAnySkin = accounts.any((a) => accountSkins.containsKey(a.id));
    return SizedBox(
      height: hasAnySkin ? 98 : 84,
      child: ListView.separated(
        physics: AppTheme.scrollPhysics,
        scrollDirection: Axis.horizontal,
        itemCount: accounts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == accounts.length) {
            return PressScale(
              onTap: () => showAccountEditorSheet(context),
              child: Container(
                width: 96,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.groupedSurface(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.hairlineColor(context),
                    width: 0.7,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_card_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      context.tr('Новый\nкошелёк', 'New\nwallet'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        height: 1.12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final acc = accounts[index];
          final skin = CardSkinCatalog.byId(accountSkins[acc.id]);
          final customSkinPath =
              CardSkinCatalog.customFilePath(accountSkins[acc.id]);
          final converted = acc.currency.code == baseCurrency.code
              ? null
              : rateTable.convert(acc.balance, baseCurrency);

          return TactileGradientCard(
            width: hasAnySkin ? 174 : 164,
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            onTap: () => showAccountDetailSheet(context, account: acc),
            skin: skin,
            customSkinPath: customSkinPath,
            showFxBadge: skin != null || customSkinPath != null,
            colors: [
              Color(acc.colorArgb),
              Color.lerp(Color(acc.colorArgb), Colors.black, 0.28)!,
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      AppIcons.byKey(acc.iconKey),
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        acc.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        acc.currency.code,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatMaskedAmount(acc.balance, hidden: privacyHidden),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    if (converted != null)
                      Text(
                        '≈ ${formatMaskedAmount(converted, hidden: privacyHidden)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 10.5,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class QuickStartCard extends StatelessWidget {
  const QuickStartCard({
    required this.accounts,
    super.key,
  });

  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  context.tr('Быстрый старт', 'Quick Start'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (accounts.isNotEmpty)
                  ActionChip(
                    avatar: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                    label: Text(
                      context.tr('Задать баланс карты', 'Set wallet balance'),
                    ),
                    onPressed: () =>
                        showAccountEditorSheet(context, existing: accounts.first),
                  )
                else
                  ActionChip(
                    avatar: const Icon(Icons.add_card_rounded, size: 16),
                    label: Text(
                      context.tr('Добавить кошелёк', 'Add wallet'),
                    ),
                    onPressed: () => showAccountEditorSheet(context),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: Text(context.tr('Записать клиента', 'Book a client')),
                  onPressed: () => showScheduleAppointmentSheet(context),
                ),
                ActionChip(
                  avatar: const Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: Text(context.tr('Внести расход', 'Log expense')),
                  onPressed: () => showNewTransactionSheet(
                    context,
                    initialKind: TransactionKind.expense,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PeriodCashflowCard extends StatelessWidget {
  const PeriodCashflowCard({
    required this.monthLabel,
    required this.selectedMonth,
    required this.summary,
    required this.prevIncome,
    required this.prevExpense,
    required this.privacyHidden,
    required this.onPrevMonth,
    required this.onResetMonth,
    required this.onNextMonth,
    this.onTapAnalytics,
    super.key,
  });

  final String monthLabel;
  final DateTime selectedMonth;
  final AnalyticsSummary summary;
  final Money prevIncome;
  final Money prevExpense;
  final bool privacyHidden;
  final VoidCallback onPrevMonth;
  final VoidCallback onResetMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onTapAnalytics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalFlowMinor =
        summary.periodIncome.minorUnits + summary.periodExpense.minorUnits;
    final incomeRatio = totalFlowMinor > 0
        ? (summary.periodIncome.minorUnits / totalFlowMinor).clamp(0.0, 1.0)
        : 0.5;

    final overallBudget = summary.budgetStatuses
        .where((b) => b.category == null)
        .firstOrNull;
    Money? safePerDay;
    if (overallBudget != null && !overallBudget.isExceeded) {
      final now = DateTime.now();
      final daysInMonth =
          DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
      final remainingDays =
          (selectedMonth.year == now.year && selectedMonth.month == now.month)
              ? (daysInMonth - now.day + 1).clamp(1, daysInMonth)
              : daysInMonth;
      safePerDay = Money(
        minorUnits: overallBudget.remainingInBase.minorUnits ~/ remainingDays,
        currency: overallBudget.remainingInBase.currency,
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  tooltip: context.tr('Предыдущий месяц', 'Previous month'),
                  onPressed: onPrevMonth,
                  icon: const Icon(Icons.chevron_left_rounded, size: 19),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: onResetMonth,
                    child: Text(
                      monthLabel.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  tooltip: context.tr('Следующий месяц', 'Next month'),
                  onPressed: onNextMonth,
                  icon: const Icon(Icons.chevron_right_rounded, size: 19),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _CompactFlowValue(
                    label: context.l10n.income,
                    value: formatMaskedAmount(
                      summary.periodIncome,
                      hidden: privacyHidden,
                      showPlusSign: true,
                    ),
                    deltaText: _momDelta(
                      context,
                      summary.periodIncome.minorUnits,
                      prevIncome.minorUnits,
                    ),
                    color: AppTheme.incomeColor(context),
                    icon: Icons.south_west_rounded,
                  ),
                ),
                Container(
                  width: 0.8,
                  height: 36,
                  color: AppTheme.hairlineColor(context),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: _CompactFlowValue(
                      label: context.l10n.expenses,
                      value: privacyHidden
                          ? '••••• ${summary.periodExpense.currency.symbol}'
                          : (summary.periodExpense.isZero
                              ? summary.periodExpense.format()
                              : (-summary.periodExpense).format()),
                      deltaText: _momDelta(
                        context,
                        summary.periodExpense.minorUnits,
                        prevExpense.minorUnits,
                      ),
                      color: AppTheme.expenseColor(context),
                      icon: Icons.north_east_rounded,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 6,
                child: totalFlowMinor == 0
                    ? Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                      )
                    : Row(
                        children: [
                          if (incomeRatio > 0)
                            Expanded(
                              flex: (incomeRatio * 1000).round(),
                              child: Container(
                                color: AppTheme.incomeColor(context),
                              ),
                            ),
                          if (incomeRatio < 1)
                            Expanded(
                              flex: ((1 - incomeRatio) * 1000).round(),
                              child: Container(
                                color: AppTheme.expenseColor(context),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            if (summary.expenseByCategory.isNotEmpty) ...[
              const SizedBox(height: 8),
              Divider(height: 1, color: AppTheme.hairlineColor(context)),
              const SizedBox(height: 7),
              InkWell(
                onTap: onTapAnalytics,
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            children: [
                              for (final share
                                  in summary.expenseByCategory.take(3))
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: Color(share.category.colorArgb),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${localizedCategoryName(context, share.category)} ${formatMaskedAmount(share.amountInBase, hidden: privacyHidden, omitZeroDecimals: true)}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        fontSize: 10.5,
                                        color: theme
                                            .colorScheme.onSurfaceVariant,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        if (onTapAnalytics != null)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (safePerDay != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.tr(
                      'Можно тратить в день (по бюджету):',
                      'Safe-to-spend daily:',
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formatMaskedAmount(
                      safePerDay,
                      hidden: privacyHidden,
                      omitZeroDecimals: true,
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String? _momDelta(BuildContext context, int curr, int prev) {
    if (prev <= 0 || curr == prev) return null;
    final pct = (((curr - prev) / prev) * 100).round();
    final sign = pct > 0 ? '+' : '';
    return context.tr('$sign$pct% к прошл.', '$sign$pct% MoM');
  }
}

class _CompactFlowValue extends StatelessWidget {
  const _CompactFlowValue({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.deltaText,
  });

  final String label;
  final String value;
  final String? deltaText;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (deltaText != null) ...[
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  deltaText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class TodayPlanSummaryCard extends StatelessWidget {
  const TodayPlanSummaryCard({
    required this.nextUpcomingText,
    required this.upcomingCount,
    required this.upcomingTodayAppts,
    required this.pendingTasksCount,
    super.key,
  });

  final String? nextUpcomingText;
  final int upcomingCount;
  final int upcomingTodayAppts;
  final int pendingTasksCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PressScale(
      onTap: () => context.go('/planner'),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SquircleBadge(
                size: 34,
                radius: 10,
                color: theme.colorScheme.primary,
                child: Icon(
                  Icons.event_note_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'План на сегодня и клиенты',
                        "Today's Plan & Clients",
                      ),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      nextUpcomingText != null
                          ? context.tr(
                              'Ближайший: $nextUpcomingText (всего: $upcomingCount)',
                              'Next: $nextUpcomingText (total: $upcomingCount)',
                            )
                          : (upcomingTodayAppts == 0 && pendingTasksCount == 0
                              ? context.tr(
                                  'Свободный день • нажать для записи',
                                  'Free day • tap to schedule',
                                )
                              : context.tr(
                                  'Клиентов: $upcomingTodayAppts • Дел: $pendingTasksCount',
                                  'Clients: $upcomingTodayAppts • Tasks: $pendingTasksCount',
                                )),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
