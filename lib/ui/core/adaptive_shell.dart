import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/features/transactions/new_transaction_sheet.dart';

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final destinations = <(IconData, IconData, String)>[
      (Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, l10n.navOverview),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, l10n.navPlanner),
      (Icons.people_alt_outlined, Icons.people_alt_rounded, l10n.navClients),
      (Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, l10n.navAnalytics),
      (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, l10n.navAccounts),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1024;
        final isTablet = width >= 600 && width < 1024;

        if (isDesktop || isTablet) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    extended: isDesktop,
                    backgroundColor: AppTheme.groupedSurface(context),
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _onSelectTab,
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      child: isDesktop
                          ? SizedBox(
                              width: 196,
                              child: FilledButton.icon(
                                onPressed: () => showNewTransactionSheet(context),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(l10n.newOperation),
                              ),
                            )
                          : FloatingActionButton.small(
                              elevation: 0,
                              onPressed: () => showNewTransactionSheet(context),
                              child: const Icon(Icons.add_rounded),
                            ),
                    ),
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isDesktop)
                                SizedBox(
                                  width: 196,
                                  child: OutlinedButton.icon(
                                    onPressed: () => context.push('/notes'),
                                    icon: const Icon(
                                      Icons.edit_note_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      context.tr('Заметки', 'Notes'),
                                    ),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: context.tr('Заметки', 'Notes'),
                                  onPressed: () => context.push('/notes'),
                                  icon: const Icon(Icons.edit_note_rounded),
                                ),
                              const SizedBox(height: 6),
                              if (isDesktop)
                                SizedBox(
                                  width: 196,
                                  child: OutlinedButton.icon(
                                    onPressed: () => context.push('/settings'),
                                    icon: const Icon(
                                      Icons.settings_outlined,
                                      size: 18,
                                    ),
                                    label: Text(l10n.settingsTitle),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: l10n.settingsTitle,
                                  onPressed: () => context.push('/settings'),
                                  icon: const Icon(Icons.settings_outlined),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: Icon(d.$1, size: 21),
                          selectedIcon: Icon(d.$2, size: 21),
                          label: Text(d.$3),
                        ),
                    ],
                  ),
                  VerticalDivider(
                    width: 1,
                    color: AppTheme.hairlineColor(context),
                  ),
                  Expanded(child: navigationShell),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          extendBody: true,
          body: navigationShell,
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.34),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: theme.colorScheme.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    showNewTransactionSheet(context);
                  },
                  child: Tooltip(
                    message: l10n.newOperation,
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(
                        Icons.add_rounded,
                        size: 24,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: FrostedGlassBar(
              borderRadius: 26,
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelectTab,
                destinations: [
                  for (final d in destinations)
                    NavigationDestination(
                      icon: Icon(d.$1, size: 20),
                      selectedIcon: Icon(d.$2, size: 20),
                      label: d.$3,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
