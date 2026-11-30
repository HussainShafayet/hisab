import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/features/search/presentation/screens/global_search_screen.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/open_entries.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/router/app_shell.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/presentation/screens/account_form_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/balance_audit_screen.dart';
import 'package:hishab/features/backup/presentation/screens/backup_screen.dart';
import 'package:hishab/features/backup/presentation/screens/csv_import_screen.dart';
import 'package:hishab/features/data_check/presentation/screens/data_check_screen.dart';
import 'package:hishab/features/bazar/presentation/screens/bazar_prices_screen.dart';
import 'package:hishab/features/bazar/presentation/screens/bazar_screen.dart';
import 'package:hishab/features/budget/presentation/screens/budget_screen.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/presentation/screens/categories_screen.dart';
import 'package:hishab/features/categories/presentation/screens/category_form_screen.dart';
import 'package:hishab/features/challenges/presentation/screens/challenge_form_screen.dart';
import 'package:hishab/features/challenges/presentation/screens/challenges_screen.dart';
import 'package:hishab/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:hishab/features/debts/presentation/screens/debt_detail_screen.dart';
import 'package:hishab/features/debts/presentation/screens/debt_form_screen.dart';
import 'package:hishab/features/debts/presentation/screens/debts_screen.dart';
import 'package:hishab/features/debts/presentation/screens/person_debts_screen.dart';
import 'package:hishab/features/debts/presentation/screens/split_bill_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goal_detail_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goal_form_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goals_screen.dart';
import 'package:hishab/features/help/presentation/screens/guide_topic_screen.dart';
import 'package:hishab/features/help/presentation/screens/help_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investment_detail_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investment_form_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investments_screen.dart';
import 'package:hishab/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:hishab/features/recurring/presentation/screens/recurring_form_screen.dart';
import 'package:hishab/features/tags/presentation/screens/tag_detail_screen.dart';
import 'package:hishab/features/fun/presentation/screens/badges_screen.dart';
import 'package:hishab/features/insights/presentation/screens/insights_screen.dart';
import 'package:hishab/features/fun/presentation/screens/wrapped_screen.dart';
import 'package:hishab/features/metals/presentation/screens/metals_screen.dart';
import 'package:hishab/features/zakat/presentation/screens/zakat_screen.dart';
import 'package:hishab/features/tags/presentation/screens/tags_screen.dart';
import 'package:hishab/features/recurring/presentation/screens/recurring_screen.dart';
import 'package:hishab/features/reports/presentation/screens/reports_screen.dart';
import 'package:hishab/features/settings/presentation/screens/more_screen.dart';
import 'package:hishab/features/settings/presentation/screens/alert_sounds_screen.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/add_several_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/transactions_screen.dart';
import 'package:hishab/features/debts/domain/debt.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

int? _idOf(GoRouterState state) =>
    int.tryParse(state.pathParameters['id'] ?? '');

class _InvalidIdScreen extends StatelessWidget {
  const _InvalidIdScreen(this.what);

  final String what;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ErrorView(
        message: tr('That is not a valid {what}.', {'what': tr(what)}),
      ),
    );
  }
}

/// The app's [GoRouter], exposed as a Riverpod provider so tests can
/// override it and so it is disposed together with the [ProviderScope].
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      // The five bottom-navigation tabs. Each branch has its own back stack.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budget,
                builder: (context, state) => const BudgetScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  // Child paths are relative: 'accounts' => /more/accounts.
                  // These open on the root navigator, so they cover the
                  // bottom bar and the global "Add" button.
                  GoRoute(
                    path: 'accounts',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const AccountsScreen(),
                    routes: [
                      // 'new' comes before ':id' so it is not read as an id.
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const AccountFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('account')
                              : AccountFormScreen(accountId: id);
                        },
                        routes: [
                          GoRoute(
                            path: 'audit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('account')
                                  : BalanceAuditScreen(accountId: id);
                            },
                          ),
                          GoRoute(
                            path: 'details',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('account')
                                  : AccountDetailScreen(accountId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'zakat',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ZakatScreen(),
                  ),
                  GoRoute(
                    path: 'wrapped',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => WrappedScreen(
                      month: DateTime.tryParse(
                        '${state.uri.queryParameters['month'] ?? ''}-01',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'insights',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const InsightsScreen(),
                  ),
                  GoRoute(
                    path: 'badges',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BadgesScreen(),
                  ),
                  GoRoute(
                    path: 'metals',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const MetalsScreen(),
                  ),
                  GoRoute(
                    path: 'help',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const HelpScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => GuideTopicScreen(
                          topicId: state.pathParameters['id'] ?? '',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'bazar',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BazarScreen(),
                    routes: [
                      GoRoute(
                        path: 'prices',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const BazarPricesScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'tags',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const TagsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('tag')
                              : TagDetailScreen(tagId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'challenges',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ChallengesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => ChallengeFormScreen(
                          preset: state.uri.queryParameters['preset'],
                        ),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('challenge')
                              : ChallengeFormScreen(challengeId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const NotificationsScreen(),
                  ),
                  GoRoute(
                    path: 'investments',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const InvestmentsScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const InvestmentFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('investment')
                              : InvestmentDetailScreen(investmentId: id);
                        },
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('investment')
                                  : InvestmentFormScreen(investmentId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'goals',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const GoalsScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final query = state.uri.queryParameters;
                          final day = DateTime.tryParse(query['day'] ?? '');
                          return GoalFormScreen(
                            prefillName: query['name'],
                            prefillDay: day == null ? null : dateOnly(day),
                            prefillIcon: query['icon'],
                          );
                        },
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('goal')
                              : GoalDetailScreen(goalId: id);
                        },
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('goal')
                                  : GoalFormScreen(goalId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'recurring',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const RecurringScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const RecurringFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('recurring item')
                              : RecurringFormScreen(ruleId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'debts',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const DebtsScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => DebtFormScreen(
                          initialPerson: state.uri.queryParameters['person'],
                          initialDirection: DebtDirection.values
                              .where(
                                (d) =>
                                    d.name ==
                                    state.uri.queryParameters['direction'],
                              )
                              .firstOrNull,
                        ),
                      ),
                      // Before ':id', which would take "split" for an id.
                      GoRoute(
                        path: 'split',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const SplitBillScreen(),
                      ),
                      // Before ':id', which would take "person" for an id.
                      GoRoute(
                        path: 'person',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => PersonDebtsScreen(
                          name: state.uri.queryParameters['name'] ?? '',
                        ),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('loan')
                              : DebtDetailScreen(debtId: id);
                        },
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('loan')
                                  : DebtFormScreen(debtId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'categories',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const CategoriesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => CategoryFormScreen(
                          initialType: CategoryType.values
                              .asNameMap()[state.uri.queryParameters['type']],
                          initialParentId: int.tryParse(
                            state.uri.queryParameters['parent'] ?? '',
                          ),
                        ),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('category')
                              : CategoryFormScreen(categoryId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'backup',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BackupScreen(),
                    routes: [
                      GoRoute(
                        path: 'import-csv',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const CsvImportScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'data-check',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const DataCheckScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const SettingsScreen(),
                    routes: [
                      GoRoute(
                        path: 'alerts',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const AlertSoundsScreen(),
                      ),
                      GoRoute(
                        path: 'page/:page',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => SettingsScreen(
                          // An unknown name shows the menu.
                          page: SettingsPage.values
                              .asNameMap()[state.pathParameters['page']],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Outside the shell, so they open full screen above the bottom bar.
      GoRoute(
        path: AppRoutes.addTransaction,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TransactionFormScreen(
          duplicateId: int.tryParse(
            state.uri.queryParameters['duplicate'] ?? '',
          ),
          payCardId: int.tryParse(state.uri.queryParameters['payCard'] ?? ''),
          payAmount: int.tryParse(state.uri.queryParameters['amount'] ?? ''),
          payUsd: int.tryParse(state.uri.queryParameters['usd'] ?? ''),
          prefillAmount: int.tryParse(
            state.uri.queryParameters['prefillAmount'] ?? '',
          ),
          prefillNote: state.uri.queryParameters['prefillNote'],
          startAccountId: int.tryParse(
            state.uri.queryParameters['account'] ?? '',
          ),
          startCategoryId: int.tryParse(
            state.uri.queryParameters['category'] ?? '',
          ),
          startType: TransactionType.values
              .asNameMap()[state.uri.queryParameters['type']],
        ),
      ),
      GoRoute(
        path: AppRoutes.search,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GlobalSearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.entries,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final args = state.extra;
          return args is FilteredEntriesArgs
              ? TransactionsScreen(
                  initialFilter: args.filter,
                  title: args.title,
                )
              : const TransactionsScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.addSeveral,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final start = state.extra;
          return AddSeveralScreen(
            start: start is AddSeveralStart ? start : null,
          );
        },
      ),
      GoRoute(
        path: '/transaction/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = _idOf(state);
          return id == null
              ? const _InvalidIdScreen('transaction')
              : TransactionFormScreen(editId: id);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
