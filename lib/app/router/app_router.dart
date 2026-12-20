import 'package:go_router/go_router.dart';
import 'package:kapital/ui/core/adaptive_shell.dart';
import 'package:kapital/ui/features/accounts/accounts_screen.dart';
import 'package:kapital/ui/features/analytics/analytics_screen.dart';
import 'package:kapital/ui/features/budgets/budgets_screen.dart';
import 'package:kapital/ui/features/clients/clients_screen.dart';
import 'package:kapital/ui/features/dashboard/dashboard_screen.dart';
import 'package:kapital/ui/features/notes/notes_screen.dart';
import 'package:kapital/ui/features/onboarding/onboarding_screen.dart';
import 'package:kapital/ui/features/planner/planner_screen.dart';
import 'package:kapital/ui/features/settings/settings_screen.dart';
import 'package:kapital/ui/features/transactions/transactions_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/overview',
  routes: [
    GoRoute(
      path: '/services',
      builder: (context, state) => const ServiceCatalogScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/notes',
      builder: (context, state) => const NotesScreen(),
    ),
    GoRoute(
      path: '/guide',
      builder: (context, state) => OnboardingGuideScreen(
        isReplay: true,
        onFinished: () => context.pop(),
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AdaptiveShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/overview',
              builder: (context, state) => const DashboardScreen(),
              routes: [
                GoRoute(
                  path: 'transactions',
                  builder: (context, state) => TransactionsScreen(
                    initialAccountId: state.uri.queryParameters['accountId'],
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/planner',
              builder: (context, state) => const PlannerScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/clients',
              builder: (context, state) => const ClientsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/analytics',
              builder: (context, state) => const AnalyticsScreen(),
              routes: [
                GoRoute(
                  path: 'budgets',
                  builder: (context, state) => const BudgetsScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/accounts',
              builder: (context, state) => const AccountsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
